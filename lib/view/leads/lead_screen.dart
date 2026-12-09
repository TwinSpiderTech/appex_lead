import 'dart:developer';

import 'package:appex_lead/component/custom_appbar.dart';
import 'package:appex_lead/component/custom_date_filter.dart';
import 'package:appex_lead/component/custom_search_bar.dart';
import 'package:appex_lead/component/custom_button.dart';
import 'package:appex_lead/component/custom_input_field.dart';
import 'package:appex_lead/controller/dash/dash_controller.dart';
import 'package:appex_lead/controller/lead/lead_controller.dart';
import 'package:appex_lead/main.dart';
import 'package:appex_lead/utils/helpers.dart';
import 'package:appex_lead/view/leads/lead_details_layout2.dart';
import 'package:appex_lead/component/summary_card.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:hugeicons/hugeicons.dart';

class LeadScreen extends StatefulWidget {
  const LeadScreen({super.key});

  @override
  State<LeadScreen> createState() => _LeadScreenState();
}

class _LeadScreenState extends State<LeadScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final cont = Get.find<LeadController>();
      cont.getLeads(reset: true, status: overDueKey);
      cont.getLeads(reset: true, status: dueTodayKey);
      // cont.getLeads(reset: true, status: completedKey);
      cont.getLeads(reset: true, status: upcomingKey);
    });
  }

  @override
  Widget build(BuildContext context) {
    final keyboardVisible = MediaQuery.of(context).viewInsets.bottom > 0;
    return GetBuilder<LeadController>(
      init: LeadController(),
      builder: (cont) {
        return Scaffold(
          appBar: PreferredSize(
            preferredSize: const Size.fromHeight(kToolbarHeight + 48),
            child: Obx(
              () => CustomAppBar(
                onNavigateBack: () {
                  cont.clearForm();
                  Get.back();
                },
                title: Get.find<DashController>().leadFormTitle.value + 's',
                actions: [
                  Obx(
                    () => Text(
                      "Total: ${cont.totalRecords.value}",
                      style: TextStyle(color: colorManager.whiteColor),
                    ),
                  ),
                  SizedBox(width: 20),
                  // Obx(
                  //   () => CustomDateFilterButton(
                  //     startDate: cont.startDate.value,
                  //     endDate: cont.endDate.value,
                  //     onDateRangeSelected: (start, end) {
                  //       cont.startDate.value = start;
                  //       cont.endDate.value = end;
                  //       cont.getLeads(
                  //         reset: true,
                  //         status: widget.isAllLeads
                  //             ? allLeadsKey
                  //             : completedKey,
                  //       );
                  //     },
                ],
                bottom: TabBar(
                  controller: cont.tabController,
                  indicatorColor: colorManager.primaryColor,
                  labelColor: colorManager.primaryColor,
                  unselectedLabelColor: colorManager.textColor,
                  tabs: [
                    Tab(
                      child: Text(
                        "Due Today",
                        style: primaryTextStyle.copyWith(
                          color: colorManager.whiteColor,
                          fontSize: 12,
                        ),
                      ),
                    ),
                    Tab(
                      child: Text(
                        "Upcoming",
                        style: primaryTextStyle.copyWith(
                          color: colorManager.whiteColor,
                          fontSize: 12,
                        ),
                      ),
                    ),
                    Tab(
                      child: Text(
                        "Overdue",
                        style: primaryTextStyle.copyWith(
                          color: colorManager.whiteColor,
                          fontSize: 12,
                        ),
                      ),
                    ),
                    // Tab(
                    //   child: Text(
                    //     "Completed",
                    //     style: primaryTextStyle.copyWith(
                    //       color: colorManager.whiteColor,
                    //       fontSize: 12,
                    //     ),
                    //   ),
                    // ),
                  ],
                ),
              ),
            ),
          ),
          backgroundColor: colorManager.bgDark,
          body: TabBarView(
            controller: cont.tabController,
            children: [
              HistoryTab(
                cont: cont,
                history: cont.ongoingLeads,
                isLoading: cont.ongoingLoading,
                status: dueTodayKey,
              ),
              HistoryTab(
                cont: cont,
                history: cont.upcomingLeads,
                isLoading: cont.upcomingLoading,
                status: upcomingKey,
              ),
              HistoryTab(
                cont: cont,
                history: cont.pendingLeads,
                isLoading: cont.pendingLoading,
                status: overDueKey,
              ),
              // HistoryTab(
              //   cont: cont,
              //   history: cont.closedLeads,
              //   isLoading: cont.closedLoading,
              //   status: completedKey,
              // ),
            ],
          ),
          floatingActionButtonLocation:
              FloatingActionButtonLocation.miniCenterDocked,
          floatingActionButton: keyboardVisible
              ? null
              : Padding(
                  padding: const EdgeInsets.symmetric(
                    vertical: 0,
                    horizontal: 32,
                  ),
                  child: Column(
                    spacing: 4,
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      SizedBox(
                        height: 50,
                        child: GetBuilder<LeadController>(
                          builder: (c) {
                            int currentPage = 1;
                            bool hasNext = false;
                            bool isLoading = false;

                            if (c.tabController.index == 0) {
                              currentPage = c.ongoingPage;
                              hasNext = c.ongoingHasNext;
                              isLoading = c.ongoingLoading.value;
                            } else if (c.tabController.index == 1) {
                              currentPage = c.upcomingPage;
                              hasNext = c.upcomingHasNext;
                              isLoading = c.upcomingLoading.value;
                            } else if (c.tabController.index == 2) {
                              currentPage = c.pendingPage;
                              hasNext = c.pendingHasNext;
                              isLoading = c.pendingLoading.value;
                            } else if (c.tabController.index == 3) {
                              currentPage = c.closedPage;
                              hasNext = c.closedHasNext;
                              isLoading = c.closedLoading.value;
                            }

                            return Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                SizedBox(
                                  width: 100,
                                  child: isLoading
                                      ? const SizedBox()
                                      : (kDebugMode || currentPage > 1)
                                      ? CustomButton(
                                          disabled: currentPage <= 1,
                                          label: "Previous",
                                          onTap: () => {
                                            currentPage > 1
                                                ? c.previousPage()
                                                : null,
                                          },
                                        )
                                      : null,
                                ),
                                if (kDebugMode || currentPage.toString() != '1')
                                  Text(
                                    "Page $currentPage",
                                    style: primaryTextStyle.copyWith(
                                      color: colorManager.textColor,
                                    ),
                                  ),
                                SizedBox(
                                  width: 100,
                                  child: isLoading
                                      ? const SizedBox()
                                      : (kDebugMode || hasNext)
                                      ? CustomButton(
                                          disabled: !hasNext,
                                          label: "Next",
                                          onTap: () => {
                                            hasNext ? c.nextPage() : null,
                                          },
                                        )
                                      : null,
                                ),
                              ],
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ),
        );
      },
    );
  }
}

class HistoryTab extends StatelessWidget {
  final LeadController cont;
  final List<Map<String, dynamic>>? history;
  final RxBool isLoading;
  final String status;

  const HistoryTab({
    super.key,
    required this.cont,
    this.history,
    required this.isLoading,
    required this.status,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        CustomSearchBar(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          hintText:
              "Search ${Get.find<DashController>().leadFormTitle.value}s...",
          controller: status == overDueKey
              ? cont.pendingSearchCont
              : status == dueTodayKey
              ? cont.ongoingSearchCont
              : status == upcomingKey
              ? cont.upcomingSearchCont
              : status == allLeadsKey
              ? cont.allSearchCont
              : cont.closedSearchCont,
          onChanged: (val) {
            cont.onSearchChanged(val, status);
          },
        ),
        Expanded(
          child: Obx(
            () => isLoading.value
                ? Center(
                    child: CircularProgressIndicator(
                      color: colorManager.dynamicColor,
                    ),
                  )
                : RefreshIndicator(
                    color: colorManager.dynamicColor,
                    onRefresh: () async {
                      await cont.getLeads(reset: true, status: status);
                    },
                    child: ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      children: [
                        if (history != null && history!.isEmpty)
                          SizedBox(
                            height: 500,
                            child: Center(
                              child: Text(
                                'No ${Get.find<DashController>().leadFormTitle.value.toLowerCase()} found!',
                                style: primaryTextStyle.copyWith(
                                  color: colorManager.textColor,
                                ),
                              ),
                            ),
                          )
                        else if (history != null)
                          ...history!.map((l) {
                            return SummaryCard(
                              title: l['business_name'] ?? '',
                              subtitle: toParameterize(
                                l['primary_next_action'] ?? '',
                              ),
                              nextFollowup: l['next_followup'] ?? '',
                              icon: HugeIcons.strokeRoundedHospital02,
                              onTap: () {
                                String url =
                                    cont.leadEndPoint.value +
                                    l['id'].toString();
                                log("${l}");
                                Get.to(
                                  () =>
                                      LeadDetailsLayout2(url: url, cont: cont),
                                );
                              },
                            );
                          }),
                        const SizedBox(height: 120),
                      ],
                    ),
                  ),
          ),
        ),
      ],
    );
  }
}
