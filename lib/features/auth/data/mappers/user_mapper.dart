import '../../models/app_user.dart';
import '../dto/user_dto.dart';

extension UserDtoMapper on UserDto {
  AppUser toModel() => AppUser(
        username: username,
        name: name,
        role: UserRole.parse(role),
        mustChangePassword: mustChangePassword,
        farmerAddress: farmerAddress,
      );
}

extension AppUserMapper on AppUser {
  UserDto toDto() => UserDto(
        username: username,
        name: name,
        role: role.name,
        mustChangePassword: mustChangePassword,
        farmerAddress: farmerAddress,
      );
}
