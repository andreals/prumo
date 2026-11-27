// Single GraphQL client for the whole app, pointed at cmd/api's /graphql.
// Rebuilt whenever the auth session changes so the Authorization header
// always matches the signed-in user.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:graphql_flutter/graphql_flutter.dart';

import '../auth/auth_controller.dart';

/// Backend base URL. Defaults to the local `make run-api` address; override
/// with `--dart-define=API_URL=https://...` for staging/prod builds.
const apiUrl = String.fromEnvironment(
  'API_URL',
  defaultValue: 'http://localhost:8080/graphql',
);

final graphqlClientProvider = Provider<GraphQLClient>((ref) {
  final session = ref.watch(authControllerProvider);

  final httpLink = HttpLink(apiUrl);
  final authLink = AuthLink(
    getToken: () async => session == null ? null : 'Bearer ${session.token}',
  );

  return GraphQLClient(
    link: authLink.concat(httpLink),
    cache: GraphQLCache(),
  );
});
