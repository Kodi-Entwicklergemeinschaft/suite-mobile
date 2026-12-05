import 'package:flutter_test/flutter_test.dart';
import 'package:template_b/feat/auth/data/models/register_request_model.dart';

RegisterRequestModel _model({
  String username = '',
  String firstName = '',
  String lastName = '',
}) => RegisterRequestModel(
  email: 'anna@example.de',
  username: username,
  password: 'Abcdef1!',
  firstName: firstName,
  lastName: lastName,
);

void main() {
  test('leaves out empty optional fields', () {
    // The backend validates "" (username "" fails its 3-char minimum), so
    // fields the CMS hides or marks optional must not be sent empty.
    expect(_model().toJson(), {
      'email': 'anna@example.de',
      'password': 'Abcdef1!',
    });
  });

  test('sends optional fields when filled', () {
    expect(
      _model(
        username: 'anna_92',
        firstName: 'Anna',
        lastName: 'Müller',
      ).toJson(),
      {
        'email': 'anna@example.de',
        'password': 'Abcdef1!',
        'username': 'anna_92',
        'firstName': 'Anna',
        'lastName': 'Müller',
      },
    );
  });
}
