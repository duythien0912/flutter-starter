import '../../../../shared/domain/entities/user.dart';

class UserModel {
  final String? userId;
  final String? externalId;
  final String? firstname;
  final String? lastname;
  final String? mobile;
  final String? email;
  final String? gender;
  final String? avatarUrl;

  UserModel({
    this.userId,
    this.externalId,
    this.firstname,
    this.lastname,
    this.mobile,
    this.email,
    this.gender,
    this.avatarUrl,
  });

  factory UserModel.fromJson(Map<String, dynamic> json) => UserModel(
        userId: json['user_id']?.toString(),
        externalId: json['external_id']?.toString(),
        firstname: json['firstname'] as String?,
        lastname: json['lastname'] as String?,
        mobile: json['mobile'] as String?,
        email: json['email'] as String?,
        gender: json['gender'] as String?,
        avatarUrl: json['avatar_url'] as String?,
      );

  Map<String, dynamic> toJson() => {
        'user_id': userId,
        'external_id': externalId,
        'firstname': firstname,
        'lastname': lastname,
        'mobile': mobile,
        'email': email,
        'gender': gender,
        'avatar_url': avatarUrl,
      };

  User toEntity() {
    return User(
      userId: userId,
      externalId: externalId,
      firstname: firstname,
      lastname: lastname,
      mobile: mobile,
      email: email,
      gender: gender,
      avatarUrl: avatarUrl,
    );
  }
}

class LoginResponseModel {
  final int status;
  final UserModel data;
  final String message;

  LoginResponseModel({
    required this.status,
    required this.data,
    required this.message,
  });

  factory LoginResponseModel.fromJson(Map<String, dynamic> json) =>
      LoginResponseModel(
        status: (json['status'] as num?)?.toInt() ?? 0,
        data: UserModel.fromJson(json['data'] as Map<String, dynamic>),
        message: json['message'] as String? ?? '',
      );
}
