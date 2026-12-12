import 'package:flutter/material.dart';

/// Every icon the app shows, in one place. The design uses thin stroke icons; Material's
/// outlined/rounded set is the closest built-in match. Swapping the icon set later is a
/// change to this file only.
abstract final class AppIcons {
  static const IconData home = Icons.home_outlined;
  static const IconData homeActive = Icons.home_rounded;
  static const IconData irrigation = Icons.water_drop_outlined;
  static const IconData irrigationActive = Icons.water_drop_rounded;
  static const IconData pump = Icons.settings_input_component_outlined;
  static const IconData pumpActive = Icons.settings_input_component_rounded;
  static const IconData prices = Icons.show_chart_rounded;
  static const IconData pricesActive = Icons.show_chart_rounded;
  static const IconData more = Icons.menu_rounded;
  static const IconData moreActive = Icons.menu_rounded;

  static const IconData brand = Icons.water_drop_outlined;
  static const IconData user = Icons.person_outline_rounded;
  static const IconData lock = Icons.lock_outline_rounded;
  static const IconData eye = Icons.visibility_outlined;
  static const IconData eyeOff = Icons.visibility_off_outlined;
  static const IconData bell = Icons.notifications_none_rounded;
  static const IconData chevronDown = Icons.keyboard_arrow_down_rounded;
  static const IconData chevronRight = Icons.chevron_right_rounded;
  static const IconData back = Icons.arrow_back_rounded;
  static const IconData check = Icons.check_rounded;
  static const IconData add = Icons.add_rounded;
  static const IconData play = Icons.play_arrow_rounded;
  static const IconData stop = Icons.stop_rounded;
  static const IconData refresh = Icons.refresh_rounded;
  static const IconData offline = Icons.cloud_off_rounded;
  static const IconData error = Icons.error_outline_rounded;
  static const IconData empty = Icons.inbox_outlined;
  static const IconData field = Icons.grass_outlined;
  static const IconData quota = Icons.water_outlined;
  static const IconData assistant = Icons.chat_bubble_outline_rounded;
  static const IconData theme = Icons.dark_mode_outlined;
  static const IconData settings = Icons.settings_outlined;
  static const IconData signOut = Icons.logout_rounded;
  static const IconData sensor = Icons.sensors_rounded;
  static const IconData location = Icons.my_location_rounded;
  static const IconData external = Icons.open_in_new_rounded;
  static const IconData send = Icons.arrow_upward_rounded;
  static const IconData newChat = Icons.edit_square;
  static const IconData history = Icons.history_rounded;
}
