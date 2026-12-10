enum UserRole { admin, manager, designer, billing, client }

extension UserRoleX on UserRole {
  String get label {
    switch (this) {
      case UserRole.admin:
        return 'Admin';
      case UserRole.manager:
        return 'Manager';
      case UserRole.designer:
        return 'Designer / Engineer';
      case UserRole.billing:
        return 'Admin / Billing';
      case UserRole.client:
        return 'Client (view-only)';
    }
  }

  String get shortLabel {
    switch (this) {
      case UserRole.admin:
        return 'Admin';
      case UserRole.manager:
        return 'Manager';
      case UserRole.designer:
        return 'Designer';
      case UserRole.billing:
        return 'Billing';
      case UserRole.client:
        return 'Client';
    }
  }

  static UserRole fromName(String name) {
    return UserRole.values.firstWhere(
          (r) => r.name == name,
      orElse: () => UserRole.designer,
    );
  }
}

class AppUser {
  final String id;
  String name;
  String email;
  UserRole role;
  String password;
  bool active;
  String lastLogin;
  String? organizationId;

  AppUser({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
    required this.password,
    this.active = true,
    this.lastLogin = 'Never',
    this.organizationId,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'email': email,
    'role': role.name,
    'password': password,
    'active': active,
    'lastLogin': lastLogin,
  };

  factory AppUser.fromJson(Map<String, dynamic> json) => AppUser(
    id: json['id'] as String,
    name: json['name'] as String,
    email: json['email'] as String,
    role: UserRoleX.fromName(json['role'] as String),
    password: json['password'] as String,
    active: json['active'] as bool? ?? true,
    lastLogin: json['lastLogin'] as String? ?? 'Never',
  );

  static List<AppUser> seed() => [
    AppUser(
      id: 'u1',
      name: 'Admin User',
      email: 'admin@civilmind.in',
      role: UserRole.admin,
      password: 'admin123',
      lastLogin: 'Today',
    ),
    AppUser(
      id: 'u2',
      name: 'Operations Lead',
      email: 'ops@civilmind.in',
      role: UserRole.manager,
      password: 'manager123',
      lastLogin: 'Yesterday',
    ),
    AppUser(
      id: 'u3',
      name: 'Design Engineer',
      email: 'design@civilmind.in',
      role: UserRole.designer,
      password: 'design123',
      lastLogin: '2 days ago',
    ),
    AppUser(
      id: 'u4',
      name: 'Billing Admin',
      email: 'billing@civilmind.in',
      role: UserRole.billing,
      password: 'billing123',
      lastLogin: '3 days ago',
    ),
  ];
}

class SopItem {
  final String id;
  String text;
  bool checked;

  SopItem({required this.id, required this.text, this.checked = false});

  Map<String, dynamic> toJson() => {'id': id, 'text': text, 'checked': checked};

  factory SopItem.fromJson(Map<String, dynamic> json) => SopItem(
    id: json['id'] as String,
    text: json['text'] as String,
    checked: json['checked'] as bool? ?? false,
  );
}

class SopCategory {
  final String id;
  String title;
  String subtitle;
  List<SopItem> items;

  SopCategory({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.items,
  });

  double get progress =>
      items.isEmpty ? 0 : items.where((i) => i.checked).length / items.length;

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'subtitle': subtitle,
    'items': items.map((i) => i.toJson()).toList(),
  };

  factory SopCategory.fromJson(Map<String, dynamic> json) => SopCategory(
    id: json['id'] as String,
    title: json['title'] as String,
    subtitle: json['subtitle'] as String,
    items: (json['items'] as List)
        .map((i) => SopItem.fromJson(i as Map<String, dynamic>))
        .toList(),
  );

  static List<SopCategory> seed() => [
    SopCategory(
      id: 's1',
      title: 'Site Mobilization SOP',
      subtitle: 'Before breaking ground on a new site',
      items: [
        SopItem(id: 'i1', text: 'Site survey and boundary verification completed', checked: true),
        SopItem(id: 'i2', text: 'Soil test report reviewed and filed', checked: true),
        SopItem(id: 'i3', text: 'Temporary fencing and site signage installed'),
        SopItem(id: 'i4', text: 'Water and power connections arranged'),
        SopItem(id: 'i5', text: 'Local authority permits confirmed on-site'),
      ],
    ),
    SopCategory(
      id: 's2',
      title: 'Concrete Pour Checklist',
      subtitle: 'Run before every structural pour',
      items: [
        SopItem(id: 'i6', text: 'Formwork inspected for alignment and leaks', checked: true),
        SopItem(id: 'i7', text: 'Reinforcement spacing matches approved drawing', checked: true),
        SopItem(id: 'i8', text: 'Concrete grade and slump test recorded'),
        SopItem(id: 'i9', text: 'Weather forecast checked for next 24 hours'),
        SopItem(id: 'i10', text: 'Curing plan and materials on site'),
      ],
    ),
    SopCategory(
      id: 's3',
      title: 'Weekly Safety Inspection',
      subtitle: 'Every Monday, all active sites',
      items: [
        SopItem(id: 'i11', text: 'PPE compliance spot-check completed'),
        SopItem(id: 'i12', text: 'Scaffolding and ladders inspected'),
        SopItem(id: 'i13', text: 'Fire extinguishers and first-aid kits checked'),
        SopItem(id: 'i14', text: 'Incident log reviewed with site supervisor'),
      ],
    ),
    SopCategory(
      id: 's4',
      title: 'Client Handover SOP',
      subtitle: 'On project completion',
      items: [
        SopItem(id: 'i15', text: 'Snag list closed out and signed off'),
        SopItem(id: 'i16', text: 'As-built drawings delivered to client'),
        SopItem(id: 'i17', text: 'Warranty documents and manuals handed over'),
        SopItem(id: 'i18', text: 'Final billing reconciled with Billing Admin'),
      ],
    ),
  ];
}
