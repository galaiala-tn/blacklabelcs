import {
  BadGatewayException,
  BadRequestException,
  Injectable,
  Logger,
  NotFoundException,
} from '@nestjs/common';
import { ConfigService } from '@nestjs/config';

export interface LatLng {
  lat: number;
  lng: number;
}

export interface RouteLeg {
  distanceKm: number;
  durationMinutes: number;
}

export interface RouteResult {
  totalDistanceKm: number;
  totalDurationMinutes: number;
  legs: RouteLeg[];
}

export interface PlaceSuggestion {
  placeId: string;
  description: string;
}

export interface AddressComponent {
  long_name: string;
  short_name: string;
  types: string[];
}

export interface PlaceDetails {
  placeId: string;
  formattedAddress: string;
  lat: number;
  lng: number;
  /** Composants Google bruts (street_number, route, locality, country...). */
  addressComponents: AddressComponent[];
  /** ROOFTOP | RANGE_INTERPOLATED | GEOMETRIC_CENTER | APPROXIMATE (geocoding uniquement). */
  locationType?: string;
}

/**
 * Wraps the Google Directions, Places & Geocoding APIs. Distance/duration used
 * for pricing must always come from here (server-side), never trusted from the
 * Flutter app.
 *
 * Places Autocomplete / Place Details / Reverse Geocoding are ALSO proxied here:
 * Google's APIs cannot be called directly from a browser (Flutter Web) due to
 * CORS, and doing so would expose the API key client-side.
 */
@Injectable()
export class MapsService {
  private readonly logger = new Logger(MapsService.name);
  private readonly apiKey: string;

  constructor(private readonly config: ConfigService) {
    this.apiKey = this.config.get<string>('googleMaps.apiKey') ?? '';
  }

  private ensureApiKey(): void {
    if (!this.apiKey) {
      throw new BadRequestException(
        'GOOGLE_MAPS_API_KEY is not configured on the backend (see .env.example)',
      );
    }
  }

  private async fetchJson(url: string, label: string): Promise<any> {
    try {
      const res = await fetch(url);
      return await res.json();
    } catch (err) {
      this.logger.error(`${label} request failed`, err as Error);
      throw new BadGatewayException(`Could not reach the ${label} service`);
    }
  }

  /**
   * Computes the route distance/duration for pickup -> [stops...] -> destination,
   * in the order given (stops are NOT re-optimized — order matters for pricing
   * and for what the chauffeur sees).
   */
  async calculateRoute(origin: LatLng, destination: LatLng, waypoints: LatLng[] = []): Promise<RouteResult> {
    this.ensureApiKey();

    const params = new URLSearchParams({
      origin: `${origin.lat},${origin.lng}`,
      destination: `${destination.lat},${destination.lng}`,
      key: this.apiKey,
    });

    if (waypoints.length > 0) {
      // no "optimize:true" — stop order must match what the customer configured
      params.set('waypoints', waypoints.map((w) => `${w.lat},${w.lng}`).join('|'));
    }

    const url = `https://maps.googleapis.com/maps/api/directions/json?${params.toString()}`;
    const json = await this.fetchJson(url, 'Google Directions');

    if (json.status !== 'OK' || !json.routes?.length) {
      throw new BadRequestException(`Could not compute route: ${json.status ?? 'unknown error'}`);
    }

    const legs = json.routes[0].legs as any[];
    const result: RouteResult = {
      totalDistanceKm: 0,
      totalDurationMinutes: 0,
      legs: [],
    };

    for (const leg of legs) {
      const distanceKm = round2(leg.distance.value / 1000);
      const durationMinutes = Math.round(leg.duration.value / 60);
      result.legs.push({ distanceKm, durationMinutes });
      result.totalDistanceKm = round2(result.totalDistanceKm + distanceKm);
      result.totalDurationMinutes += durationMinutes;
    }

    return result;
  }

  /** Direct pickup -> destination distance, ignoring stops. Used as the pricing baseline. */
  async calculateDirectDistance(origin: LatLng, destination: LatLng): Promise<RouteResult> {
    return this.calculateRoute(origin, destination, []);
  }

  /**
   * Server-side proxy for Google Places Autocomplete.
   * `sessionToken` should be reused for the whole search session (autocomplete +
   * the final place-details call) so Google bills it as a single session.
   * `country` (ISO alpha-2, ex: "tn") restricts the suggestions to that country.
   */
  async autocompletePlaces(
    input: string,
    sessionToken?: string,
    language = 'fr',
    country?: string,
  ): Promise<PlaceSuggestion[]> {
    this.ensureApiKey();

    const trimmed = input?.trim() ?? '';
    if (trimmed.length === 0) {
      return [];
    }

    const params = new URLSearchParams({
      input: trimmed,
      key: this.apiKey,
      language,
    });
    if (sessionToken) {
      params.set('sessiontoken', sessionToken);
    }
    if (country) {
      params.set('components', `country:${country.toLowerCase()}`);
    }

    const url = `https://maps.googleapis.com/maps/api/place/autocomplete/json?${params.toString()}`;
    const json = await this.fetchJson(url, 'Google Places');

    // ZERO_RESULTS is a normal "nothing matches yet" response, not an error.
    if (json.status === 'ZERO_RESULTS') {
      return [];
    }
    if (json.status !== 'OK') {
      this.logger.warn(`Places Autocomplete non-OK status: ${json.status} ${json.error_message ?? ''}`);
      throw new BadRequestException(`Could not fetch suggestions: ${json.status ?? 'unknown error'}`);
    }

    return (json.predictions as any[]).map((p) => ({
      placeId: p.place_id,
      description: p.description,
    }));
  }

  /** Resolves a place_id (from autocompletePlaces) into address + components + lat/lng. */
  async getPlaceDetails(placeId: string, sessionToken?: string, language = 'fr'): Promise<PlaceDetails> {
    this.ensureApiKey();

    if (!placeId) {
      throw new BadRequestException('placeId is required');
    }

    const params = new URLSearchParams({
      place_id: placeId,
      key: this.apiKey,
      language,
      fields: 'place_id,formatted_address,geometry,address_components',
    });
    if (sessionToken) {
      params.set('sessiontoken', sessionToken);
    }

    const url = `https://maps.googleapis.com/maps/api/place/details/json?${params.toString()}`;
    const json = await this.fetchJson(url, 'Google Places');

    if (json.status !== 'OK' || !json.result) {
      throw new BadRequestException(`Could not fetch place details: ${json.status ?? 'unknown error'}`);
    }

    const result = json.result;
    return {
      placeId,
      formattedAddress: result.formatted_address,
      lat: result.geometry.location.lat,
      lng: result.geometry.location.lng,
      addressComponents: result.address_components ?? [],
    };
  }

  /**
   * Reverse geocoding (lat/lng -> adresse).
   * `resultType` ex: "street_address|premise|subpremise"
   * `locationType` ex: "ROOFTOP|RANGE_INTERPOLATED"
   * Lance NotFoundException (404) sur ZERO_RESULTS pour que le client puisse
   * retenter sans filtres de précision.
   */
  async reverseGeocode(
    lat: number,
    lng: number,
    language = 'fr',
    resultType?: string,
    locationType?: string,
  ): Promise<PlaceDetails> {
    this.ensureApiKey();

    if (!Number.isFinite(lat) || !Number.isFinite(lng)) {
      throw new BadRequestException('lat and lng must be valid numbers');
    }

    const params = new URLSearchParams({
      latlng: `${lat},${lng}`,
      key: this.apiKey,
      language,
    });
    if (resultType) params.set('result_type', resultType);
    if (locationType) params.set('location_type', locationType);

    const url = `https://maps.googleapis.com/maps/api/geocode/json?${params.toString()}`;
    const json = await this.fetchJson(url, 'Google Geocoding');

    if (json.status === 'ZERO_RESULTS') {
      throw new NotFoundException('No address found for this position');
    }
    if (json.status !== 'OK' || !json.results?.length) {
      this.logger.warn(`Geocoding non-OK status: ${json.status} ${json.error_message ?? ''}`);
      throw new BadRequestException(`Could not reverse geocode: ${json.status ?? 'unknown error'}`);
    }

    const r = json.results[0];
    return {
      placeId: r.place_id,
      formattedAddress: r.formatted_address,
      lat: r.geometry.location.lat,
      lng: r.geometry.location.lng,
      locationType: r.geometry.location_type,
      addressComponents: r.address_components ?? [],
    };
  }
}

function round2(value: number): number {
  return Math.round((value + Number.EPSILON) * 100) / 100;
}