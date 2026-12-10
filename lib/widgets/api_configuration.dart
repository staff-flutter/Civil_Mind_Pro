class ApiConfig {
  // Verified live at https://bmbbackend.com/api (responds
  // {"message":"API is running successfully!"}).
  //
  // IMPORTANT: baseUrl is deliberately WITHOUT "/api" — every endpoint
  // constant below already starts with "/api/auth/v1/...". Adding
  // "/api" here too will double it up to "/api/api/auth/v1/..." and
  // break every request. Don't "fix" this to match what's said out
  // loud ("the base url is bmbbackend.com/api") — this is correct.
  static const String baseUrl = 'https://bmbbackend.com';

  // Auth
  static const String register = '/api/auth/v1/register';                         // 1
  static const String login = '/api/auth/v1/login';                               // 2
  static const String forgotPassword = '/api/auth/v1/forgot-password';            // 3
  static String resetPassword(String userId, String token) =>
      '/api/auth/v1/reset-password/$userId/$token';                               // 4
  static const String isAuthenticated = '/api/auth/v1/isauthenticated';           // 5
  static const String me = '/api/auth/v1/me';                                     // 6
  static const String logout = '/api/auth/v1/logout';                             // 7
  static String profileImage(String organizationId, String userId) =>
      '/api/auth/v1/$organizationId/$userId/profile-image';                       // 8

  // Users
  static const String users = '/api/auth/v1/';                                    // 9
  static const String usersDropdown = '/api/auth/v1/drop-down';                   // 9A


  // Organization
  static const String registerOrganization = '/api/organization/v1/register';    // 10
  static const String organizations = '/api/organization/v1/';                   // 11
  static String organization(String id) => '/api/organization/v1/$id';           // 12 GET, 13 PATCH, 14 DELETE
  static String organizationImage(String organizationId) => '/api/organization/v1/$organizationId/image'; // 13A PUT

  // Projects
  static String projects(String organizationId) => '/api/projects/v1/$organizationId';                    // 15 GET, 16 POST
  static String projectsDropdown(String organizationId) => '/api/projects/v1/$organizationId/dropdown';   // 17
  static String project(String organizationId, String projectId) =>
      '/api/projects/v1/$organizationId/$projectId';                                                      // 18 GET, 19 PATCH, 20 DELETE

  // Material categories
  static String materialCategories(String organizationId) => '/api/material-category/v1/$organizationId'; // 21 GET, 24 POST
  static String materialCategoriesInactive(String organizationId) =>
      '/api/material-category/v1/$organizationId/inactive';                                               // 22
  static String materialCategoriesDropdown(String organizationId) =>
      '/api/material-category/v1/$organizationId/dropdown';                                               // 23
  static String materialCategory(String organizationId, String categoryId) =>
      '/api/material-category/v1/$organizationId/$categoryId';                                            // 25 GET, 26 PATCH, 27 DELETE
  static String materialCategoryHardDelete(String organizationId, String categoryId) =>
      '/api/material-category/v1/$organizationId/$categoryId/hard-delete';                                // 28
  static String materialCategoryRecover(String organizationId, String categoryId) =>
      '/api/material-category/v1/$organizationId/$categoryId/recover';                                    // 29

  // Material items
  static String materialItems(String organizationId) => '/api/material-items/v1/$organizationId';         // 30 GET, 32 POST
  static String materialItemsInactive(String organizationId) =>
      '/api/material-items/v1/$organizationId/inactive';                                                  // 31
  static String materialItemsRecoverBulk(String organizationId) =>
      '/api/material-items/v1/$organizationId/recover';                                                   // 33
  static String materialItemsDropdown(String organizationId, String categoryId) =>
      '/api/material-items/v1/$organizationId/$categoryId/dropdown';                                      // 34
  static String materialItem(String organizationId, String itemId) =>
      '/api/material-items/v1/$organizationId/$itemId';                                                   // 35 GET, 36 PATCH, 37 DELETE
  static String materialItemHardDelete(String organizationId, String itemId) =>
      '/api/material-items/v1/$organizationId/$itemId/hard-delete';                                       // 38
  static String materialItemRecover(String organizationId, String itemId) =>
      '/api/material-items/v1/$organizationId/$itemId/recover';                                           // 39

  // Labour categories
  static String labourCategories(String organizationId) => '/api/labour-category/v1/$organizationId';     // 40 GET, 43 POST
  static String labourCategoriesDropdown(String organizationId) =>
      '/api/labour-category/v1/$organizationId/dropdown';                                                 // 41
  static String labourCategoriesInactive(String organizationId) =>
      '/api/labour-category/v1/$organizationId/inactive';                                                 // 42
  static String labourCategory(String organizationId, String categoryId) =>
      '/api/labour-category/v1/$organizationId/$categoryId';                                              // 44 GET, 45 PATCH, 47 DELETE
  static String labourCategoryRecover(String organizationId, String categoryId) =>
      '/api/labour-category/v1/$organizationId/$categoryId/recover';                                      // 46
  static String labourCategoryForceDelete(String organizationId, String categoryId) =>
      '/api/labour-category/v1/$organizationId/$categoryId/force';                                        // 48

  // Labour items
  static String labourItems(String organizationId) => '/api/labour-items/v1/$organizationId';           // 49 GET, 51 POST
  static String labourItemsInactive(String organizationId) =>
      '/api/labour-items/v1/$organizationId/inactive';                                                  // 50
  static String labourItem(String organizationId, String itemId) =>
      '/api/labour-items/v1/$organizationId/$itemId';                                                   // 52 GET, 53 PATCH, 54 DELETE
  static String labourItemForceDelete(String organizationId, String itemId) =>
      '/api/labour-items/v1/$organizationId/$itemId/force';                                           // 55
  static String labourItemRecover(String organizationId, String itemId) =>
      '/api/labour-items/v1/$organizationId/$itemId/recover';                                         // 56

  // ───────────────────────────────────────────────────────────────
  // NOTE: Many endpoints below share one URL across several HTTP
  // methods (e.g. POST / GET / PATCH on the same path), so there is
  // one constant per URL. The comment on each shows the method(s)
  // and the endpoint numbers from the API doc.
  // ───────────────────────────────────────────────────────────────

  // Project classification
  static String projectClassification(String organizationId, String projectId) =>
      '/api/project-classification/v1/$organizationId/$projectId';                                        // 57 POST, 58 GET, 59 PATCH

  // Project appointments
  static String appointments(String organizationId, String projectId) =>
      '/api/appointment/v1/$organizationId/$projectId';                                                   // 60 POST, 61 GET
  static String appointment(String organizationId, String projectId, String appointmentId) =>
      '/api/appointment/v1/$organizationId/$projectId/$appointmentId';                                    // 62 GET
  static String appointmentVerify(String organizationId, String projectId, String appointmentId) =>
      '/api/appointment/v1/$organizationId/$projectId/$appointmentId/verify';                             // 63 PATCH

  // Evidence
  static String evidences(String organizationId, String projectId) =>
      '/api/evidence/v1/$organizationId/$projectId';                                                      // 64 POST (multipart), 65 GET
  static String evidencesBulk(String organizationId, String projectId) =>
      '/api/evidence/v1/$organizationId/$projectId/bulk';                                                 // 66A POST (multipart, field "files")
  static String evidence(String organizationId, String projectId, String evidenceId) =>
      '/api/evidence/v1/$organizationId/$projectId/$evidenceId';                                            // 66 GET

  // Life cycle gates
  static String lifeCycleInit(String organizationId, String projectId) =>
      '/api/life-cycle/v1/$organizationId/$projectId/init';                                               // 67 POST
  static String lifeCycleGates(String organizationId, String projectId) =>
      '/api/life-cycle/v1/$organizationId/$projectId';                                                    // 68 GET
  static String lifeCycleGate(String organizationId, String projectId, String gateId) =>
      '/api/life-cycle/v1/$organizationId/$projectId/$gateId';                                            // 69 GET, 70 PATCH
  static String lifeCycleGateLock(String organizationId, String projectId, String gateId) =>
      '/api/life-cycle/v1/$organizationId/$projectId/$gateId/lock';                                       // 71 PATCH

  // Inspection lots
  static String inspectionLots(String organizationId, String projectId) =>
      '/api/inspection/v1/$organizationId/$projectId';                                                    // 72 POST, 73 GET (?gateId=)
  static String inspectionLot(String organizationId, String projectId, String lotId) =>
      '/api/inspection/v1/$organizationId/$projectId/$lotId';                                             // 74 GET, 75 PATCH
  static String inspectionLotRelease(String organizationId, String projectId, String lotId) =>
      '/api/inspection/v1/$organizationId/$projectId/$lotId/release';                                     // 76 PATCH

  // Controls (STOP / NCR / RFI / CHANGE)
  static String controls(String organizationId, String projectId) =>
      '/api/control/v1/$organizationId/$projectId';                                                       // 77 POST, 78 GET (?status=)
  static String control(String organizationId, String projectId, String controlId) =>
      '/api/control/v1/$organizationId/$projectId/$controlId';                                            // 79 GET
  static String controlClose(String organizationId, String projectId, String controlId) =>
      '/api/control/v1/$organizationId/$projectId/$controlId/close';                                      // 80 PATCH
  static String controlsPaginated(String organizationId, String projectId) =>
      '/api/control/v2/$organizationId/$projectId';

  // Legal sources
  static String legalSources(String organizationId, String projectId) =>
      '/api/legalsource/v1/$organizationId/$projectId';                                                   // 81 POST, 82 GET
  static String legalSource(String organizationId, String projectId, String sourceId) =>
      '/api/legalsource/v1/$organizationId/$projectId/$sourceId';                                         // 83 GET, 84 PATCH
  static String legalSourceVerify(String organizationId, String projectId, String sourceId) =>
      '/api/legalsource/v1/$organizationId/$projectId/$sourceId/verify';                                  // 85 PATCH

  // Statutory forms
  static String statutoryFormsInit(String organizationId, String projectId) =>
      '/api/statutoryform/v1/$organizationId/$projectId/init';                                            // 86 POST
  static String statutoryForms(String organizationId, String projectId) =>
      '/api/statutoryform/v1/$organizationId/$projectId';                                                 // 87 GET (?gateId=)
  static String statutoryForm(String organizationId, String projectId, String formId) =>
      '/api/statutoryform/v1/$organizationId/$projectId/$formId';                                         // 88 GET, 89 PATCH
  static String statutoryFormSign(String organizationId, String projectId, String formId) =>
      '/api/statutoryform/v1/$organizationId/$projectId/$formId/sign';                                    // 90 PATCH
  static String statutoryFormProofs(String organizationId, String projectId, String formId) =>
      '/api/statutoryform/v1/$organizationId/$projectId/$formId/proofs';

  // Defects
  // (note: the route prefix really is "defectRoutes" with a capital R)
  static String defects(String organizationId, String projectId) =>
      '/api/defectRoutes/v1/$organizationId/$projectId';                                                  // 91 POST (multipart), 92 GET (?status=&severity=)
  static String defectsDeleted(String organizationId, String projectId) =>
      '/api/defectRoutes/v1/$organizationId/$projectId/deleted';                                          // 93 GET
  static String defect(String organizationId, String projectId, String defectId) =>
      '/api/defectRoutes/v1/$organizationId/$projectId/$defectId';                                        // 94 GET, 98 DELETE (soft)
  static String defectDetails(String organizationId, String projectId, String defectId) =>
      '/api/defectRoutes/v1/$organizationId/$projectId/$defectId/details';                                // 95 PATCH
  static String defectStatus(String organizationId, String projectId, String defectId) =>
      '/api/defectRoutes/v1/$organizationId/$projectId/$defectId/status';                                 // 96 PATCH
  static String defectMedia(String organizationId, String projectId, String defectId) =>
      '/api/defectRoutes/v1/$organizationId/$projectId/$defectId/media';                                  // 97 PATCH (multipart)
  static String defectRecover(String organizationId, String projectId, String defectId) =>
      '/api/defectRoutes/v1/$organizationId/$projectId/$defectId/recover';                                // 99 PATCH
  static String defectHardDelete(String organizationId, String projectId, String defectId) =>
      '/api/defectRoutes/v1/$organizationId/$projectId/$defectId/hard';                                   // 100 DELETE

  // Rate master categories
  static String rateMasterCategoriesInitialize(String organizationId) =>
      '/api/rate-master-category/v1/$organizationId/initialize';                                          // 101 POST
  static String rateMasterCategoriesDropdown(String organizationId) =>
      '/api/rate-master-category/v1/$organizationId/dropdown';                                            // 102 GET
  static String rateMasterCategoriesInactive(String organizationId) =>
      '/api/rate-master-category/v1/$organizationId/inactive';                                            // 103 GET
  static String rateMasterCategories(String organizationId) =>
      '/api/rate-master-category/v1/$organizationId';                                                     // 104 POST, 105 GET
  static String rateMasterCategory(String organizationId, String categoryId) =>
      '/api/rate-master-category/v1/$organizationId/$categoryId';                                         // 106 GET, 107 PATCH, 110 DELETE (permanent)
  static String rateMasterCategoryDeactivate(String organizationId, String categoryId) =>
      '/api/rate-master-category/v1/$organizationId/$categoryId/deactivate';                              // 108 PATCH
  static String rateMasterCategoryRecover(String organizationId, String categoryId) =>
      '/api/rate-master-category/v1/$organizationId/$categoryId/recover';                                 // 109 PATCH

  // Rate master items
  static String rateMasterItemsInactive(String organizationId) =>
      '/api/rate-master-item/v1/$organizationId/inactive';                                                // 111 GET
  static String rateMasterItems(String organizationId) =>
      '/api/rate-master-item/v1/$organizationId';                                                         // 112 POST, 113 GET (?categoryId=&confidence=)
  static String rateMasterItemImage(String organizationId, String itemId) =>
      '/api/rate-master-item/v1/$organizationId/$itemId/image';                                           // 112A PUT
  static String rateMasterItem(String organizationId, String itemId) =>
      '/api/rate-master-item/v1/$organizationId/$itemId';                                                 // 114 GET, 115 PATCH, 118 DELETE (permanent)
  static String rateMasterItemDeactivate(String organizationId, String itemId) =>
      '/api/rate-master-item/v1/$organizationId/$itemId/deactivate';                                      // 116 PATCH
  static String rateMasterItemRecover(String organizationId, String itemId) =>
      '/api/rate-master-item/v1/$organizationId/$itemId/recover';                                         // 117 PATCH

  // Formula categories
  static String formulaCategoriesInitialize(String organizationId) =>
      '/api/formula-category/v1/$organizationId/initialize';                                              // 119 POST
  static String formulaCategoriesDropdown(String organizationId) =>
      '/api/formula-category/v1/$organizationId/dropdown';                                                // 120 GET
  static String formulaCategoriesInactive(String organizationId) =>
      '/api/formula-category/v1/$organizationId/inactive';                                                // 121 GET
  static String formulaCategories(String organizationId) =>
      '/api/formula-category/v1/$organizationId';                                                         // 122 POST, 123 GET
  static String formulaCategory(String organizationId, String categoryId) =>
      '/api/formula-category/v1/$organizationId/$categoryId';                                             // 124 GET, 125 PATCH, 128 DELETE (permanent)
  static String formulaCategoryDeactivate(String organizationId, String categoryId) =>
      '/api/formula-category/v1/$organizationId/$categoryId/deactivate';                                  // 126 PATCH
  static String formulaCategoryRecover(String organizationId, String categoryId) =>
      '/api/formula-category/v1/$organizationId/$categoryId/recover';                                     // 127 PATCH
}