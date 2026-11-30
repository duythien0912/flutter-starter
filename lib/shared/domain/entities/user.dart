import 'package:equatable/equatable.dart';

class User extends Equatable {
  final String? userId;
  final String? externalId;
  final String? firstname;
  final String? lastname;
  final String? mobile;
  final String? email;
  final String? gender;
  final String? avatarUrl;

  const User({
    this.userId,
    this.externalId,
    this.firstname,
    this.lastname,
    this.mobile,
    this.email,
    this.gender,
    this.avatarUrl,
  });

  bool get hasFirstName => firstname != null && firstname!.isNotEmpty;

  String? get localPhone => mobile?.replaceFirst(RegExp(r'^\+?84'), '0');

  @override
  List<Object?> get props => [
        userId,
        externalId,
        firstname,
        lastname,
        mobile,
        email,
        gender,
        avatarUrl,
      ];
}
