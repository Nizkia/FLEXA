class ServiceItem {
  final String serviceId;
  final String serviceName;
  final String categoryName;
  final String providerName;
  final String userIdSP; // ✅ Add this

  ServiceItem({
    required this.serviceId,
    required this.serviceName,
    required this.categoryName,
    required this.providerName,
    required this.userIdSP, // ✅ Include in constructor
  });
}
