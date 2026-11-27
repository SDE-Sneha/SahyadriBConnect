const amplifyConfig = '''
{
  "version": "1",
  "auth": {
    "aws_region": "us-west-2",
    "user_pool_id": "us-west-2_xd8tigReu",
    "user_pool_client_id": "2sn7lili2k9c906u6ig6r1n09i",
    "username_attributes": [
      "email"
    ],
    "standard_required_attributes": [
      "email"
    ],
    "user_verification_types": [
      "email"
    ],
    "unauthenticated_identities_enabled": false
  }
}
''';