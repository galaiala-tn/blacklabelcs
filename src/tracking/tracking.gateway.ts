import { Logger } from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import {
  ConnectedSocket,
  MessageBody,
  OnGatewayConnection,
  OnGatewayDisconnect,
  OnGatewayInit,
  SubscribeMessage,
  WebSocketGateway,
  WebSocketServer,
  WsException,
} from '@nestjs/websockets';
import { Namespace, Socket } from 'socket.io';
import * as jwt from 'jsonwebtoken';
import { SupabaseService } from '../supabase/supabase.service';
import { AppRole } from '../common/enums';

interface SocketUser {
  id: string;
  role: AppRole;
}

interface LocationUpdatePayload {
  reservationId: string;
  lat: number;
  lng: number;
  heading?: number;
  speedKmh?: number;
}

interface JoinReservationPayload {
  reservationId: string;
}

interface LastLocation {
  reservationId: string;
  lat: number;
  lng: number;
  heading?: number;
  speedKmh?: number;
  at: string;
  ts: number;
}

/** Une position plus vieille que ça n'est plus rejouée à un client qui rejoint. */
const LAST_LOCATION_MAX_AGE_MS = 2 * 60 * 1000;
/** Pas d'écriture en base si le chauffeur n'a pas bougé (renvoi périodique à l'arrêt). */
const PERSIST_MIN_INTERVAL_MS = 30 * 1000;

/**
 * Namespace: /tracking
 *
 * Chauffeur app  -> emits "location:update" every few seconds while a trip
 *                   is active. Broadcast first, persisted to tracking_history after.
 * Customer/Admin -> emits "reservation:join" with a reservationId to receive
 *                   "location:update" events for that trip's room. If the chauffeur
 *                   already sent a recent position, it is replayed immediately.
 *
 * Auth: the Supabase access_token is passed as `auth: { token }` (or
 * `?token=` query param) on connection and verified against
 * SUPABASE_JWT_SECRET — same trust boundary as the REST JwtStrategy.
 * Authentication runs as a socket.io MIDDLEWARE: an unauthenticated socket never
 * reaches "connected", and client.data.user is always set before any event.
 */
@WebSocketGateway({ namespace: '/tracking', cors: { origin: '*' } })
export class TrackingGateway
  implements OnGatewayInit, OnGatewayConnection, OnGatewayDisconnect
{
  // Avec un namespace, Nest injecte le Namespace (pas le Server racine).
  @WebSocketServer()
  server!: Namespace;

  private readonly logger = new Logger(TrackingGateway.name);

  /** Dernière position connue par réservation (mémoire : rejouée aux clients qui rejoignent). */
  private readonly lastLocations = new Map<string, LastLocation>();

  constructor(
    private readonly config: ConfigService,
    private readonly supabase: SupabaseService,
  ) {}

  afterInit(server: Namespace) {
    server.use((client: Socket, next: (err?: Error) => void) => {
      this.authenticate(client)
        .then((user) => {
          (client.data as { user: SocketUser }).user = user;
          next();
        })
        .catch((err: Error) => {
          this.logger.warn(`Rejected socket connection: ${err.message}`);
          // Message court côté client : permet à l'app de rafraîchir son token si expiré.
          next(new Error(err.name === 'TokenExpiredError' ? 'token_expired' : 'unauthorized'));
        });
    });
  }

  handleConnection(client: Socket) {
    const user = (client.data as { user?: SocketUser }).user;
    this.logger.debug(`Socket connected: ${client.id} (user ${user?.id}, role ${user?.role})`);
  }

  handleDisconnect(client: Socket) {
    this.logger.debug(`Socket disconnected: ${client.id}`);
  }

  @SubscribeMessage('reservation:join')
  handleJoin(@ConnectedSocket() client: Socket, @MessageBody() payload: JoinReservationPayload) {
    if (!payload || typeof payload.reservationId !== 'string') {
      throw new WsException('reservationId required');
    }
    // TODO sécurité : vérifier que l'utilisateur est le client, le chauffeur assigné
    // ou un admin de cette réservation avant de le laisser rejoindre la room.
    client.join(this.room(payload.reservationId));

    // Un client qui ouvre l'écran en cours de route reçoit tout de suite la dernière position
    const last = this.lastLocations.get(payload.reservationId);
    if (last && Date.now() - last.ts < LAST_LOCATION_MAX_AGE_MS) {
      client.emit('location:update', {
        reservationId: last.reservationId,
        lat: last.lat,
        lng: last.lng,
        heading: last.heading,
        speedKmh: last.speedKmh,
        at: last.at,
      });
    }
    return { joined: payload.reservationId };
  }

  @SubscribeMessage('reservation:leave')
  handleLeave(@ConnectedSocket() client: Socket, @MessageBody() payload: JoinReservationPayload) {
    client.leave(this.room(payload.reservationId));
    return { left: payload.reservationId };
  }

  @SubscribeMessage('location:update')
  async handleLocationUpdate(
    @ConnectedSocket() client: Socket,
    @MessageBody() payload: LocationUpdatePayload,
  ) {
    const user = (client.data as { user?: SocketUser }).user;
    if (!user || user.role !== AppRole.CHAUFFEUR) {
      throw new WsException('Only chauffeurs can push location updates');
    }

    if (
      !payload ||
      typeof payload.reservationId !== 'string' ||
      !Number.isFinite(payload.lat) ||
      !Number.isFinite(payload.lng) ||
      Math.abs(payload.lat) > 90 ||
      Math.abs(payload.lng) > 180
    ) {
      return { ok: false };
    }

    const at = new Date().toISOString();

    // 1) TEMPS RÉEL D'ABORD : on diffuse avant toute écriture en base
    //    (2 requêtes Supabase = plusieurs centaines de ms de retard sinon).
    this.server.to(this.room(payload.reservationId)).emit('location:update', {
      reservationId: payload.reservationId,
      lat: payload.lat,
      lng: payload.lng,
      heading: payload.heading,
      speedKmh: payload.speedKmh,
      at,
    });
    this.rememberLocation({ ...payload, at, ts: Date.now() });

    // 2) Persistance en arrière-plan (n'empêche ni ne retarde la diffusion)
    void this.persist(client, user, payload);

    return { ok: true };
  }

  /** Used by other services (e.g. ReservationsService) to push status events over the same room. */
  broadcastReservationEvent(reservationId: string, event: string, payload: unknown) {
    this.server.to(this.room(reservationId)).emit(event, payload);
    // Course terminée / annulée : on n'a plus besoin de la dernière position
    const status = (payload as { status?: string } | null)?.status;
    if (event === 'status:update' && ['completed', 'cancelled', 'canceled'].includes(status ?? '')) {
      this.lastLocations.delete(reservationId);
    }
  }

  private rememberLocation(loc: LastLocation) {
    this.lastLocations.set(loc.reservationId, loc);
    // Nettoyage opportuniste pour éviter toute croissance de la Map
    if (this.lastLocations.size > 500) {
      const limit = Date.now() - 10 * 60 * 1000;
      for (const [key, value] of this.lastLocations) {
        if (value.ts < limit) this.lastLocations.delete(key);
      }
    }
  }

  private async persist(client: Socket, user: SocketUser, payload: LocationUpdatePayload) {
    try {
      // On saute les doublons (renvoi périodique à l'arrêt) pour ne pas gonfler tracking_history
      const data = client.data as {
        lastPersist?: { lat: number; lng: number; ts: number };
      };
      const prev = data.lastPersist;
      const now = Date.now();
      if (
        prev &&
        prev.lat === payload.lat &&
        prev.lng === payload.lng &&
        now - prev.ts < PERSIST_MIN_INTERVAL_MS
      ) {
        return;
      }
      data.lastPersist = { lat: payload.lat, lng: payload.lng, ts: now };

      // Persist a breadcrumb (feeds tracking history / admin live map)
      const { error: insertError } = await this.supabase
        .getClient()
        .from('tracking_history')
        .insert({
          reservation_id: payload.reservationId,
          chauffeur_id: user.id,
          lat: payload.lat,
          lng: payload.lng,
          heading: payload.heading ?? null,
          speed_kmh: payload.speedKmh ?? null,
        });
      if (insertError) this.logger.warn(`tracking_history insert failed: ${insertError.message}`);

      // Keep chauffeurs.current_lat/lng fresh for the admin dashboard's live view
      const { error: updateError } = await this.supabase
        .getClient()
        .from('chauffeurs')
        .update({ current_lat: payload.lat, current_lng: payload.lng })
        .eq('id', user.id);
      if (updateError) this.logger.warn(`chauffeurs update failed: ${updateError.message}`);
    } catch (err) {
      this.logger.warn(`Location persistence failed: ${(err as Error).message}`);
    }
  }

  private room(reservationId: string) {
    return `reservation:${reservationId}`;
  }

  /**
   * Retourne l'id utilisateur (claim `sub`) d'un access_token Supabase valide.
   *  - HS256 (ancien secret partagé) : vérification locale, sans appel réseau.
   *  - ES256 / RS256 (clés de signature asymétriques, cas des projets récents) :
   *    validation par Supabase Auth, indépendante de l'algorithme.
   */
  private async verifyToken(token: string): Promise<string> {
    const header = jwt.decode(token, { complete: true })?.header;

    if (header?.alg === 'HS256') {
      const secret = this.config.get<string>('supabase.jwtSecret');
      if (secret) {
        const decoded = jwt.verify(token, secret, { algorithms: ['HS256'] }) as { sub: string };
        return decoded.sub;
      }
    }

    const { data, error } = await this.supabase.getClient().auth.getUser(token);
    if (error || !data?.user) {
      const err = new Error(error?.message ?? 'Invalid token');
      if (/expired/i.test(err.message)) err.name = 'TokenExpiredError';
      throw err;
    }
    return data.user.id;
  }

  private async authenticate(client: Socket): Promise<SocketUser> {
    const token =
      (client.handshake.auth?.token as string | undefined) ??
      (client.handshake.query?.token as string | undefined);

    if (!token) throw new Error('Missing auth token');

    const userId = await this.verifyToken(token);

    const { data, error } = await this.supabase
      .getClient()
      .from('profiles')
      .select('id, role, is_active')
      .eq('id', userId)
      .single();

    if (error || !data || !data.is_active) throw new Error('Invalid user');

    return { id: data.id, role: data.role as AppRole };
  }
}
