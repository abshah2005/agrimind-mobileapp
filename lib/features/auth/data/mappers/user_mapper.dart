import '../../../../core/network/json.dart';
import '../../models/app_user.dart';
import '../../models/device_session.dart';
import '../dto/user_dto.dart';

extension UserDtoMapper on UserDto {
  AppUser toModel() => AppUser(
        username: username,
        name: name,
        role: UserRole.parse(role),
        mustChangePassword: mustChangePassword,
        farmerAddress: farmerAddress,
        language: AppLanguage.parse(preferredLanguage),
        quietHoursStart: quietHoursStart,
        quietHoursEnd: quietHoursEnd,
      );
}

extension AppUserMapper on AppUser {
  UserDto toDto() => UserDto(
        username: username,
        name: name,
        role: role.name,
        mustChangePassword: mustChangePassword,
        farmerAddress: farmerAddress,
        preferredLanguage: language.code,
        quietHoursStart: quietHoursStart,
        quietHoursEnd: quietHoursEnd,
      );
}

extension DeviceSessionDtoMapper on DeviceSessionDto {
  DeviceSession toModel() => DeviceSession(
        id: json.str('session_id'),
        isMobile: json.strOrNull('client') == 'mobile',
        isCurrent: json.boolOrNull('current') ?? false,
        createdAt: json.dateTime('created_at'),
        lastUsedAt: json.dateTime('last_used_at'),
        deviceName: json.strOrNull('device_name'),
        userAgent: json.strOrNull('user_agent'),
        receivesPush: json.boolOrNull('push') ?? false,
      );
}
