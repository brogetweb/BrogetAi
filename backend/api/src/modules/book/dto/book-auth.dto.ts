import { IsEmail, IsIn, IsOptional, IsString, Matches, MaxLength, MinLength } from 'class-validator';

export class BookRegisterDto {
  @IsString()
  @MinLength(2)
  fullName!: string;

  @IsEmail()
  email!: string;

  @IsString()
  @Matches(/^\d{10}$/)
  phone!: string;

  @IsString()
  @MinLength(6)
  password!: string;

  @IsOptional()
  @IsString()
  city?: string;

  @IsOptional()
  @IsIn(['Male', 'Female', 'Other'])
  gender?: string;
}

export class BookLoginDto {
  @IsString()
  @MinLength(3)
  emailOrPhone!: string;

  @IsString()
  @MinLength(6)
  password!: string;
}

export class BookChangePasswordDto {
  @IsString()
  @MinLength(6)
  currentPassword!: string;

  @IsString()
  @MinLength(8)
  newPassword!: string;
}

export class BookRefreshDto {
  @IsString()
  @MinLength(20)
  @MaxLength(2000)
  refreshToken!: string;
}
