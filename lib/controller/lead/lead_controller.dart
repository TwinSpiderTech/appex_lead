import 'dart:async';
import 'dart:developer';

import 'package:appex_lead/main.dart';
import 'package:appex_lead/utils/helpers.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class LeadController extends GetxController
    with GetSingleTickerProviderStateMixin {
  final GlobalKey<FormState> complaintformKey = GlobalKey<FormState>();
  RxBool loading = false.obs;
  bool pageLoading = false;

  final TextEditingController subjectCont = TextEditingController(),
      complaintCont = TextEditingController(),
      phoneCont = TextEditingController();
  Rx<DateTime?> startDate = Rx<DateTime?>(null);
  Rx<DateTime?> endDate = Rx<DateTime?>(null);

  String? get currentTabStatus {
    switch (tabController.index) {
      case 0:
        return dueTodayKey;
      case 1:
        return upcomingKey;
      case 2:
        return overDueKey;
      default:
        return null;
    }
  }

  final TextEditingController pendingSearchCont = TextEditingController(),
      ongoingSearchCont = TextEditingController(),
      upcomingSearchCont = TextEditingController(),
      allSearchCont = TextEditingController(),
      closedSearchCont = TextEditingController();
  Map<String, dynamic>? selectedCategory;
  RxString leadEndPoint = "".obs;
  late TabController tabController;
  // Tab-based states
  List<Map<String, dynamic>>? pendingLeads,
      ongoingLeads,
      upcomingLeads,
      closedLeads,
      allLeads,
      physicalVerificationPendingLeads;
  int pendingPage = 1,
      ongoingPage = 1,
      upcomingPage = 1,
      closedPage = 1,
      pvpPage = 1,
      allLeadPage = 1;
  bool pendingHasNext = false,
      ongoingHasNext = false,
      upcomingHasNext = false,
      closedHasNext = false,
      allLeadsHasNext = false,
      pvpHasNext = false;
  RxBool pendingLoading = false.obs,
      ongoingLoading = false.obs,
      upcomingLoading = false.obs,
      closedLoading = false.obs,
      allLeadsLoading = false.obs,
      physicalVerificationPendingLoading = false.obs;

  RxInt totalRecords = 0.obs;

  bool isLoaded = false;
  String complaintNO = '';
  Timer? _searchTimer;

  @override
  void onInit() async {
    super.onInit();
    tabController = TabController(length: 3, vsync: this);
    tabController.addListener(() {
      if (!tabController.indexIsChanging) {
        update();
      }
    });
  }

  clearForm() {
    selectedCategory = null;
    subjectCont.clear();
    phoneCont.clear();
    complaintCont.clear();
    loading.value = false;
    pageLoading = false;
    isLoaded = false;
    complaintNO = '';
    pendingSearchCont.clear();
    ongoingSearchCont.clear();
    upcomingSearchCont.clear();
    allSearchCont.clear();
    closedSearchCont.clear();
    update();
  }

  setLoading(bool value) {
    loading.value = value;
  }

  Future<Map<String, dynamic>?> loadLeadDetails(String url) async {
    try {
      isLoaded = true;
      var res = await api.getLeadDetails(url);
      log("Lead Details Response: $res");
      if (res != null &&
          (res['status'] == 200 || res['response_status'] == 'success')) {
        var data = res['data'] ?? {};
        return Map<String, dynamic>.from(data);
      }
      update();
      return null;
    } catch (e) {
      log("Error in loadLeadDetails: $e");
      return null;
    }
  }

  Future<void> getLeads({
    bool reset = false,
    String? status,
    Map<String, dynamic>? extraParams,
  }) async {
    int currentPage;
    String? searchQuery;
    if (status == overDueKey) {
      if (reset) pendingPage = 1;
      currentPage = pendingPage;
      searchQuery = pendingSearchCont.text;
      pendingLoading.value = true;
    } else if (status == dueTodayKey) {
      if (reset) ongoingPage = 1;
      currentPage = ongoingPage;
      searchQuery = ongoingSearchCont.text;
      ongoingLoading.value = true;
    } else if (status == completedKey) {
      if (reset) closedPage = 1;
      currentPage = closedPage;
      searchQuery = closedSearchCont.text;
      closedLoading.value = true;
    } else if (status == upcomingKey) {
      if (reset) upcomingPage = 1;
      currentPage = upcomingPage;
      searchQuery = upcomingSearchCont.text;
      upcomingLoading.value = true;
    } else if (status == allLeadsKey) {
      if (reset) allLeadPage = 1;
      currentPage = allLeadPage;
      searchQuery = allSearchCont.text;
      allLeadsLoading.value = true;
    } else if (extraParams != null &&
        extraParams['ownership_status'] == 'physical_verification_pending') {
      if (reset) pvpPage = 1;
      currentPage = pvpPage;
      searchQuery = pendingSearchCont.text;
      physicalVerificationPendingLoading.value = true;
    } else {
      loading.value = true;
      return;
    }

    update();

    log(
      "Fetching Leads for status: $status, page: $currentPage, search: $searchQuery, extraParams: $extraParams",
    );
    final response = await api.getLeads(
      currentPage,
      status: status,
      search: searchQuery,
      startDate: startDate.value != null
          ? formatDateToString(startDate.value!)
          : null,
      endDate: endDate.value != null
          ? formatDateToString(endDate.value!)
          : null,
      extraParams: extraParams,
    );
    log("Leads Response for $status: $response");

    if (response != null && response['response_status'] == 'success') {
      var data = response['data'] ?? [];
      leadEndPoint.value = dig(data, ['detail_endpoint']) ?? '';
      bool hasNext = dig(response, ['meta', 'next_page']) ?? true;
      totalRecords.value = dig(response, ['meta', 'total']) ?? 0;

      prettyPrint(data);

      List<Map<String, dynamic>> fetchedHistory =
          List<Map<String, dynamic>>.from(
            dig(data, ['table_record'])?.map((e) => e).toList() ?? [],
          );

      if (status == overDueKey) {
        pendingLeads = fetchedHistory;
        pendingHasNext = hasNext;
      } else if (status == dueTodayKey) {
        ongoingLeads = fetchedHistory;
        ongoingHasNext = hasNext;
      } else if (status == completedKey) {
        closedLeads = fetchedHistory;
        closedHasNext = hasNext;
      } else if (status == upcomingKey) {
        upcomingLeads = fetchedHistory;
        upcomingHasNext = hasNext;
      } else if (status == allLeadsKey) {
        allLeads = fetchedHistory;
        allLeadsHasNext = hasNext;
      } else if (extraParams != null &&
          extraParams['ownership_status'] == 'physical_verification_pending') {
        physicalVerificationPendingLeads = fetchedHistory;
        pvpHasNext = hasNext;
      }
    } else {
      if (status == overDueKey) {
        pendingLeads = [];
        pendingHasNext = false;
      } else if (status == dueTodayKey) {
        ongoingLeads = [];
        ongoingHasNext = false;
      } else if (status == completedKey) {
        closedLeads = [];
        closedHasNext = false;
      } else if (status == upcomingKey) {
        upcomingLeads = [];
        upcomingHasNext = false;
      } else if (status == allLeadsKey) {
        allLeads = [];
        allLeadsHasNext = false;
      }
    }

    loading.value = false;
    pendingLoading.value = false;
    ongoingLoading.value = false;
    upcomingLoading.value = false;
    closedLoading.value = false;
    allLeadsLoading.value = false;
    physicalVerificationPendingLoading.value = false;
    update();
  }

  void nextPage({String? status}) async {
    if (status == completedKey) {
      if (!closedHasNext) return;
      closedPage++;
    } else if (status == allLeadsKey) {
      if (!allLeadsHasNext) return;
      allLeadPage++;
    } else if (tabController.index == 0) {
      if (!ongoingHasNext) return;
      ongoingPage++;
      status = dueTodayKey;
    } else if (tabController.index == 1) {
      if (!upcomingHasNext) return;
      upcomingPage++;
      status = upcomingKey;
    } else if (tabController.index == 2) {
      if (!pendingHasNext) return;
      pendingPage++;
      status = overDueKey;
    } else if (tabController.index == 3) {
      if (!closedHasNext) return;
      closedPage++;
      status = completedKey;
    }

    if (status != null) await getLeads(status: status);
  }

  void previousPage({String? status}) async {
    if (status == completedKey) {
      if (closedPage <= 1) return;
      closedPage--;
    } else if (status == allLeadsKey) {
      if (allLeadPage <= 1) return;
      allLeadPage--;
    } else if (tabController.index == 0) {
      if (ongoingPage <= 1) return;
      ongoingPage--;
      status = dueTodayKey;
    } else if (tabController.index == 1) {
      if (upcomingPage <= 1) return;
      upcomingPage--;
      status = upcomingKey;
    } else if (tabController.index == 2) {
      if (pendingPage <= 1) return;
      pendingPage--;
      status = overDueKey;
    } else if (tabController.index == 3) {
      if (closedPage <= 1) return;
      closedPage--;
      status = completedKey;
    }

    if (status != null) await getLeads(status: status);
  }

  List<Map<String, dynamic>> complaintsCategories = [];

  void onSearchChanged(
    String value,
    String? status, {
    Map<String, dynamic>? extraParams,
  }) {
    _searchTimer?.cancel();
    _searchTimer = Timer(const Duration(milliseconds: 500), () {
      if (value.length >= 3 || value.isEmpty) {
        getLeads(reset: true, status: status, extraParams: extraParams);
      }
    });
  }
}
