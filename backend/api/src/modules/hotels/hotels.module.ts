import { Module } from '@nestjs/common';
import { MongooseModule } from '@nestjs/mongoose';
import { AuthModule } from '../auth/auth.module';
import { BookModule } from '../book/book.module';
import { Traveller, TravellerSchema } from '../book/schemas/traveller.schema';
import { BookRazorpayClient } from '../wallet/razorpay.client';
import { BosHotelClient } from './bos-hotel.client';
import { HotelOrdersService } from './hotel-orders.service';
import { HotelController } from './hotel.controller';
import { HotelService } from './hotel.service';
import { HotelOrder, HotelOrderSchema } from './schemas/hotel-order.schema';

@Module({
  imports: [
    AuthModule,
    BookModule,
    MongooseModule.forFeature([
      { name: HotelOrder.name, schema: HotelOrderSchema },
      { name: Traveller.name, schema: TravellerSchema },
    ]),
  ],
  controllers: [HotelController],
  providers: [BosHotelClient, HotelService, HotelOrdersService, BookRazorpayClient],
})
export class HotelsModule {}
