import { Controller, Get, Query } from '@nestjs/common';
import { MapsService } from './maps.service';

// Si votre contrôleur existant a des guards (ex: @UseGuards(JwtAuthGuard)),
// gardez-les. Fusionnez simplement les trois routes ci-dessous.
@Controller('maps')
export class MapsController {
  constructor(private readonly maps: MapsService) {}

  // GET /maps/autocomplete?input=&sessionToken=&country=tn&language=fr
  @Get('autocomplete')
  autocomplete(
    @Query('input') input: string,
    @Query('sessionToken') sessionToken?: string,
    @Query('country') country?: string,
    @Query('language') language?: string,
  ) {
    return this.maps.autocompletePlaces(input, sessionToken, language ?? 'fr', country);
  }

  // GET /maps/place-details?placeId=&sessionToken=&language=fr
  @Get('place-details')
  placeDetails(
    @Query('placeId') placeId: string,
    @Query('sessionToken') sessionToken?: string,
    @Query('language') language?: string,
  ) {
    return this.maps.getPlaceDetails(placeId, sessionToken, language ?? 'fr');
  }

  // GET /maps/reverse-geocode?lat=&lng=&language=fr[&resultType=&locationType=]
  @Get('reverse-geocode')
  reverseGeocode(
    @Query('lat') lat: string,
    @Query('lng') lng: string,
    @Query('language') language?: string,
    @Query('resultType') resultType?: string,
    @Query('locationType') locationType?: string,
  ) {
    return this.maps.reverseGeocode(
      parseFloat(lat),
      parseFloat(lng),
      language ?? 'fr',
      resultType,
      locationType,
    );
  }
}