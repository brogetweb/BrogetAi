import { Module } from '@nestjs/common';
import { ConfigModule, ConfigService } from '@nestjs/config';
import { MongooseModule } from '@nestjs/mongoose';
import { AgentsModule } from './modules/agents/agents.module';
import { BusModule } from './modules/bus/bus.module';
import { HotelsModule } from './modules/hotels/hotels.module';
import { CreditModule } from './modules/credit/credit.module';
import { CustomersModule } from './modules/customers/customers.module';
// KYC is paused. Restore this import when document checks are needed again.
// import { KycModule } from './modules/kyc/kyc.module';
import { AuthModule } from './modules/auth/auth.module';
import { BookModule } from './modules/book/book.module';
import { FlightsModule } from './modules/flights/flights.module';
import { HealthModule } from './modules/health/health.module';
import { MediaModule } from './modules/media/media.module';
import { WalletModule } from './modules/wallet/wallet.module';

@Module({
  imports: [
    ConfigModule.forRoot({ isGlobal: true }),
    MongooseModule.forRootAsync({
      inject: [ConfigService],
      useFactory: (config: ConfigService) => {
        const uri = config.get<string>('MONGODB_URI');
        if (!uri) throw new Error('MONGODB_URI is required');
        return { uri, serverSelectionTimeoutMS: 5000 };
      },
    }),
    MediaModule,
    HealthModule,
    AuthModule,
    AgentsModule,
    CreditModule,
    CustomersModule,
    // KycModule,
    WalletModule,
    BookModule,
    FlightsModule,
    BusModule,
    HotelsModule,
  ],
})
export class AppModule {}
