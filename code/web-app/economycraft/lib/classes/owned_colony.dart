import 'package:economycraft/classes/modals/company.dart';

/// The answer to "which colony does the player own?". [colony] is null when
/// they own none, so a null [OwnedColony] can mean the request failed.
typedef OwnedColony = ({Company? colony});
