import { Body, Controller, Get, HttpCode, Param, Post, Query, Req, StreamableFile, UseGuards } from '@nestjs/common';
import { AccessTokenGuard } from '../auth/access-token.guard';
import type { TravellerAccessPayload } from '../book/book.types';
import { TravellerTokenGuard } from '../book/traveller-token.guard';
import { FlightRazorpayVerifyDto } from '../flights/dto/flight-checkout.dto';
import { BosBusClient } from './bos-bus.client';
import { BusOrdersService } from './bus-orders.service';
import { BusService } from './bus.service';
import { BusCancelDto, BusCheckoutDto, BusSearchDto, BusSeatMapDto } from './dto/bus.dto';

type TravellerRequest = { traveller: TravellerAccessPayload };

@Controller('book/bus')
export class BusController {
  constructor(
    private readonly buses: BusService,
    private readonly orders: BusOrdersService,
    private readonly bos: BosBusClient,
  ) {}

  @Get('health')
  health() {
    return { ok: true, environment: this.bos.environment(), registrationId: this.bos.registrationId(), baseUrl: this.bos.baseUrl(), publicKeyConfigured: this.bos.publicKeyConfigured() };
  }

  @Get('cities')
  async cities(@Query('q') q?: string) {
    return { cities: await this.buses.findCities(typeof q === 'string' ? q.slice(0, 40) : '') };
  }

  @Get('available')
  available() {
    return this.buses.listAvailable();
  }

  @Post('search')
  @HttpCode(200)
  search(@Body() body: BusSearchDto) {
    return this.buses.search(body.from, body.to, body.date);
  }

  @Post('seat-map')
  @HttpCode(200)
  async seatMap(@Body() body: BusSeatMapDto) {
    return (await this.buses.seatMap(body.searchId, body.busId, body.boardingId, body.droppingId)).view;
  }

  @Post('checkout')
  @HttpCode(200)
  @UseGuards(TravellerTokenGuard)
  checkout(@Req() req: TravellerRequest, @Body() body: BusCheckoutDto) {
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

  @Get('orders/:requestId/cancel')
  @UseGuards(TravellerTokenGuard)
  cancelQuote(@Req() req: TravellerRequest, @Param('requestId') requestId: string) {
    return this.orders.cancelQuote(req.traveller.sub, requestId);
  }

  @Post('orders/:requestId/cancel')
  @HttpCode(200)
  @UseGuards(TravellerTokenGuard)
  cancel(@Req() req: TravellerRequest, @Param('requestId') requestId: string, @Body() body: BusCancelDto) {
    return this.orders.cancel(req.traveller.sub, requestId, body.expectedRefund);
  }

  @Get('orders/:requestId/ticket')
  @UseGuards(TravellerTokenGuard)
  async ticket(@Req() req: TravellerRequest, @Param('requestId') requestId: string) {
    const file = await this.orders.ticketPdf(req.traveller.sub, requestId);
    return new StreamableFile(file.body, { type: 'application/pdf', disposition: `attachment; filename="${file.filename}"` });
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
