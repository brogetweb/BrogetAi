import { Type } from 'class-transformer';
import { ArrayMaxSize, ArrayMinSize, IsArray, IsIn, IsInt, IsNumber, IsOptional, IsString, Matches, Max, MaxLength, Min, MinLength, ValidateNested } from 'class-validator';

export const MAX_SEATS = 6;

export class BusSearchDto {
  @Matches(/^\d{1,7}$/, { message: 'Choose the city you are leaving from.' })
  from!: string;

  @Matches(/^\d{1,7}$/, { message: 'Choose the city you are going to.' })
  to!: string;

  @Matches(/^\d{4}-\d{2}-\d{2}$/, { message: 'Choose a travel date.' })
  date!: string;
}

export class BusSeatMapDto {
  @IsString()
  @MaxLength(40)
  searchId!: string;

  @Matches(/^\d{1,5}$/)
  busId!: string;

  @IsOptional()
  @IsString()
  @MaxLength(60)
  boardingId?: string;

  @IsOptional()
  @IsString()
  @MaxLength(60)
  droppingId?: string;
}

export class BusPassengerDto {
  @IsString()
  @MinLength(1)
  @MaxLength(12)
  seat!: string;

  @Matches(/^[A-Za-z][A-Za-z .']{1,59}$/, { message: 'Enter each passenger name in English letters, as on their ID.' })
  name!: string;

  @IsIn(['male', 'female'])
  gender!: 'male' | 'female';

  @Type(() => Number)
  @IsInt({ message: 'Enter the age of each passenger.' })
  @Min(1, { message: 'Enter the age of each passenger.' })
  @Max(110, { message: 'Enter the age of each passenger.' })
  age!: number;

  @IsOptional()
  @Matches(/^\d{4}-\d{2}-\d{2}$/)
  dob?: string;

  /** 1 PAN, 2 passport, 3 voter ID, 4 Aadhaar (BOS id_Type). */
  @IsOptional()
  @IsIn([1, 2, 3, 4])
  idType?: 1 | 2 | 3 | 4;

  @IsOptional()
  @Matches(/^[A-Za-z0-9]{6,20}$/, { message: 'Enter a valid ID number.' })
  idNumber?: string;
}

export class BusCheckoutDto extends BusSeatMapDto {
  @IsArray()
  @ArrayMinSize(1)
  @ArrayMaxSize(MAX_SEATS, { message: `You can book up to ${MAX_SEATS} seats at a time.` })
  @ValidateNested({ each: true })
  @Type(() => BusPassengerDto)
  passengers!: BusPassengerDto[];

  @Matches(/^[6-9]\d{9}$/, { message: 'Enter a valid 10-digit mobile number.' })
  mobile!: string;

  /** Seat fare the visitor saw. The server prices the seats itself and refuses when it is different. */
  @Type(() => Number)
  @IsNumber()
  @Min(0)
  expectedFare!: number;
}

export class BusCancelDto {
  /** Refund the visitor agreed to. Cancelling stops if the operator would now give less. */
  @Type(() => Number)
  @IsNumber()
  @Min(0)
  expectedRefund!: number;
}
