import { Type } from 'class-transformer';
import { ArrayMaxSize, ArrayMinSize, IsArray, IsIn, IsInt, IsNumber, IsOptional, IsString, Matches, Max, MaxLength, Min, MinLength, ValidateNested } from 'class-validator';

export const MAX_ROOMS = 4;
export const MAX_ADULTS_PER_ROOM = 4;

export class HotelRoomDto {
  @Type(() => Number)
  @IsInt()
  @Min(1, { message: 'Each room needs at least one adult.' })
  @Max(MAX_ADULTS_PER_ROOM, { message: `Up to ${MAX_ADULTS_PER_ROOM} adults can stay in one room.` })
  adults!: number;
}

export class HotelSearchDto {
  /** "City" or "Hotel", as the destination list gave it. */
  @IsIn(['City', 'Hotel'])
  key!: 'City' | 'Hotel';

  /** BOS label such as "Goa,Goa,India". */
  @IsString()
  @MinLength(2)
  @MaxLength(160)
  place!: string;

  @Matches(/^\d{4}-\d{2}-\d{2}$/, { message: 'Choose a check-in date.' })
  checkIn!: string;

  @Matches(/^\d{4}-\d{2}-\d{2}$/, { message: 'Choose a check-out date.' })
  checkOut!: string;

  @IsArray()
  @ArrayMinSize(1)
  @ArrayMaxSize(MAX_ROOMS, { message: `You can book up to ${MAX_ROOMS} rooms at a time.` })
  @ValidateNested({ each: true })
  @Type(() => HotelRoomDto)
  rooms!: HotelRoomDto[];
}

export class HotelDetailsDto {
  @IsString()
  @MaxLength(40)
  searchId!: string;

  @IsString()
  @Matches(/^[\w-]{1,40}$/)
  hotelId!: string;
}

export class HotelGuestDto {
  @IsIn(['Mr', 'Ms', 'Mrs'])
  title!: 'Mr' | 'Ms' | 'Mrs';

  @Matches(/^[A-Za-z][A-Za-z .']{0,39}$/, { message: 'Enter each first name in English letters, as on the photo ID.' })
  firstName!: string;

  @Matches(/^[A-Za-z][A-Za-z .']{0,39}$/, { message: 'Enter each last name in English letters, as on the photo ID.' })
  lastName!: string;
}

export class HotelRoomGuestsDto {
  @IsArray()
  @ArrayMinSize(1)
  @ArrayMaxSize(MAX_ADULTS_PER_ROOM)
  @ValidateNested({ each: true })
  @Type(() => HotelGuestDto)
  adults!: HotelGuestDto[];
}

export class HotelCheckoutDto extends HotelDetailsDto {
  @IsString()
  @Matches(/^\d{1,3}$/)
  planId!: string;

  @IsArray()
  @ArrayMinSize(1)
  @ArrayMaxSize(MAX_ROOMS)
  @ValidateNested({ each: true })
  @Type(() => HotelRoomGuestsDto)
  rooms!: HotelRoomGuestsDto[];

  @Matches(/^[6-9]\d{9}$/, { message: 'Enter a valid 10-digit mobile number.' })
  mobile!: string;

  @IsString()
  @MinLength(3, { message: 'Enter your address.' })
  @MaxLength(160)
  address!: string;

  @Matches(/^[1-9]\d{5}$/, { message: 'Enter a valid 6-digit PIN code.' })
  pinCode!: string;

  @IsOptional()
  @Matches(/^[A-Za-z]{5}\d{4}[A-Za-z]$/, { message: 'Enter a valid PAN.' })
  pan?: string;

  @IsOptional()
  @IsString()
  @MaxLength(300)
  requests?: string;

  /** Stay price the visitor saw. The server prices the room itself and refuses when it is different. */
  @Type(() => Number)
  @IsNumber()
  @Min(0)
  expectedFare!: number;
}

export class HotelCancelDto {
  /** Lets the traveller confirm they read the hotel's cancellation rules. */
  @IsIn([true])
  confirm!: true;
}
