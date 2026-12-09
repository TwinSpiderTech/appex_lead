import 'package:appex_lead/component/custom_appbar.dart';
import 'package:appex_lead/component/custom_button.dart';
import 'package:appex_lead/component/custom_date_filter.dart';
import 'package:appex_lead/controller/dash/dash_controller.dart';
import 'package:appex_lead/controller/lead/lead_controller.dart';
import 'package:appex_lead/main.dart';
import 'package:appex_lead/utils/helpers.dart';
import 'package:appex_lead/view/leads/lead_screen.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class LeadHistory extends StatefulWidget {
  final bool isAllLeads;
  final bool isHistory;
  const LeadHistory({
    super.key,
    this.isAllLeads = false,
    this.isHistory = false,
  });

  @override
  State<LeadHistory> createState() => _LeadHistoryState();
}

class _LeadHistoryState extends State<LeadHistory> {
  @override
  void initState() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final cont = Get.find<LeadController>();
      cont.getLeads(
        reset: true,
        status: widget.isAllLeads ? allLeadsKey : completedKey,
      );
    });
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    final keyboardVisible = MediaQuery.of(context).viewInsets.bottom > 0;
    return GetBuilder<LeadController>(
      init: LeadController(),
      builder: (cont) {
        return Scaffold(
          backgroundColor: colorManager.bgDark,
          appBar: PreferredSize(
            preferredSize: widget.isAllLeads || widget.isHistory
                ? Size.fromHeight(kToolbarHeight)
                : const Size.fromHeight(kToolbarHeight + 48),
            child: Obx(
              () => CustomAppBar(
                onNavigateBack: () {
                  cont.clearForm();
                  Get.back();
                },
                title: widget.isAllLeads
                    ? Get.find<DashController>().allLeadsTitle.value
                    : Get.find<DashController>().complatedLeadsTitle.value,
                actions: [
                  Obx(
                    () => Text(
                      "Total: ${cont.totalRecords.value}",
                      style: TextStyle(color: colorManager.whiteColor),
                    ),
                  ),
                  Obx(
                    () => CustomDateFilterButton(
                      startDate: cont.startDate.value,
                      endDate: cont.endDate.value,
                      onDateRangeSelected: (start, end) {
                        cont.startDate.value = start;
                        cont.endDate.value = end;
                        cont.getLeads(
                          reset: true,
                          status: widget.isAllLeads
                              ? allLeadsKey
                              : completedKey,
                        );
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                ],
              ),
            ),
          ),

          body: Column(
            children: [
              Obx(
                () => ActiveDateFilterBanner(
                  startDate: cont.startDate.value,
                  endDate: cont.endDate.value,
                  onClear: () {
                    cont.startDate.value = null;
                    cont.endDate.value = null;
                    cont.getLeads(
                      reset: true,
                      status: widget.isAllLeads ? allLeadsKey : completedKey,
                    );
                  },
                ),
              ),
              Expanded(
                child: HistoryTab(
                  cont: cont,
                  history: widget.isAllLeads ? cont.allLeads : cont.closedLeads,
                  isLoading: widget.isAllLeads
                      ? cont.allLeadsLoading
                      : cont.closedLoading,
                  status: widget.isAllLeads ? allLeadsKey : completedKey,
                ),
              ),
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

                            currentPage = c.allLeadPage;
                            hasNext = c.allLeadsHasNext;
                            isLoading = c.allLeadsLoading.value;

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
                                                ? c.previousPage(
                                                    status: allLeadsKey,
                                                  )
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
                                            hasNext
                                                ? c.nextPage(
                                                    status: allLeadsKey,
                                                  )
                                                : null,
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
