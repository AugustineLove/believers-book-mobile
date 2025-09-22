class AppUser {
  final String uid;
  final String firstName;
  final String lastName;
  final String email;
  final String gender;

  AppUser({
    required this.uid,
    required this.firstName,
    required this.lastName,
    required this.email,
    required this.gender,
  });

  factory AppUser.fromMap(Map<String, dynamic> data) => AppUser(
        uid: data['uid'],
        firstName: data['firstName'],
        lastName: data['lastName'],
        email: data['email'],
        gender: data['gender'],
      );

  Map<String, dynamic> toMap() => {
        'uid': uid,
        'firstName': firstName,
        'lastName': lastName,
        'email': email,
        'gender': gender,
      };
}
