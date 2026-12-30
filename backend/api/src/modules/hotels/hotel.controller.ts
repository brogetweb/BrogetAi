import { Body, Controller, Get, HttpCode, Param, Post, Query, Req, UseGuards } from '@nestjs/common';
import { AccessTokenGuard } from '../auth/access-token.guard';
import type { TravellerAccessPayload } from '../book/book.types';
import { TravellerTokenGuard } from '../book/traveller-token.guard';
import { FlightRazorpayVerifyDto } from '../flights/dto/flight-checkout.dto';
import { BosHotelClient } from './bos-hotel.client';
import { HotelCancelDto, HotelCheckoutDto, HotelDetailsDto, HotelSearchDto } from './dto/hotel.dto';
import { HotelOrdersService } from './hotel-orders.service';
import { HotelService } from './hotel.service';

type TravellerRequest = { traveller: TravellerAccessPayload };

@Controller('book/hotels')
export class HotelController {
  constructor(
    private readonly hotels: HotelService,
    private readonly orders: HotelOrdersService,
    private readonly bos: BosHotelClient,
  ) {}

  @Get('health')
  health() {
    return { ok: true, environment: this.bos.environment(), registrationId: this.bos.registrationId(), baseUrl: this.bos.baseUrl(), publicKeyConfigured: this.bos.publicKeyConfigured() };
  }

  @Get('places')
  async places(@Query('q') q?: string) {
    return { places: await this.hotels.findPlaces(typeof q === 'string' ? q.slice(0, 40) : '') };
  }

  @Post('search')
  @HttpCode(200)
  search(@Body() body: HotelSearchDto) {
    return this.hotels.search(body);
  }

  @Post('details')
  @HttpCode(200)
  async details(@Body() body: HotelDetailsDto) {
    const { search, detail } = await this.hotels.detail(body.searchId, body.hotelId);
    return { environment: this.hotels.environment(), stay: search.stay, hotel: detail };
  }

  @Post('checkout')
  @HttpCode(200)
  @UseGuards(TravellerTokenGuard)
  checkout(@Req() req: TravellerRequest, @Body() body: HotelCheckoutDto) {
    return this.orders.checkout(req.traveller.sub, body);
  }

  @Get('orders')
  @UseGuards(TravellerTokenGuard)
  async list(@Req() req: TravellerRequest) {
    return { orders: await this.orders.list(req.traveller.sub) };
  }

  @Get('orders/:requestId')
  @UseGuards(TravellerTokenGuard)
  status(@Req() req: TravellerRequest, @Param('requestId') requestId: string) {
    return this.orders.status(req.traveller.sub, requestId);
  }

  @Post('orders/:requestId/confirm-test')
  @HttpCode(200)
  @UseGuards(TravellerTokenGuard)
  confirmTest(@Req() req: TravellerRequest, @Param('requestId') requestId: string) {
    return this.orders.confirmTest(req.traveller.sub, requestId);
  }

  /** The Razorpay signature is the proof of payment. */
  @Post('orders/:requestId/razorpay/verify')
  @HttpCode(200)
  @UseGuards(TravellerTokenGuard)
  verify(@Param('requestId') requestId: string, @Body() body: FlightRazorpayVerifyDto) {
    return this.orders.verifyRazorpay(requestId, body);
  }

  @Post('orders/:requestId/cancel')
  @HttpCode(200)
  @UseGuards(TravellerTokenGuard)
  cancel(@Req() req: TravellerRequest, @Param('requestId') requestId: string, @Body() _body: HotelCancelDto) {
    return this.orders.cancel(req.traveller.sub, requestId);
  }

  @Get('admin/orders')
  @UseGuards(AccessTokenGuard)
  adminOrders() {
    return this.orders.listForAdmin();
  }

  @Post('admin/orders/:requestId/refund')
  @HttpCode(200)
  @UseGuards(AccessTokenGuard)
  adminRefund(@Param('requestId') requestId: string) {
    return this.orders.refundByAdmin(requestId);
  }
}
