import { Module } from '@nestjs/common';
import { MongooseModule } from '@nestjs/mongoose';
import { AuthModule } from '../auth/auth.module';
import { BookModule } from '../book/book.module';
import { Traveller, TravellerSchema } from '../book/schemas/traveller.schema';
import { BookRazorpayClient } from '../wallet/razorpay.client';
import { BosBusClient } from './bos-bus.client';
import { BusOrdersService } from './bus-orders.service';
import { BusController } from './bus.controller';
import { BusService } from './bus.service';
import { BusOrder, BusOrderSchema } from './schemas/bus-order.schema';

@Module({
  imports: [
    AuthModule,
    BookModule,
    MongooseModule.forFeature([
      { name: BusOrder.name, schema: BusOrderSchema },
      { name: Traveller.name, schema: TravellerSchema },
    ]),
  ],
  controllers: [BusController],
  providers: [BosBusClient, BusService, BusOrdersService, BookRazorpayClient],
})
export class BusModule {}
