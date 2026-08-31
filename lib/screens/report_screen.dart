import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../config/theme/app_colors.dart';
import '../config/theme/app_text_styles.dart';
import '../models/order_model.dart';
import '../providers/pos_provider.dart';
import '../widgets/app_drawer.dart';

class ReportScreen extends StatefulWidget {
  const ReportScreen({super.key});

  @override
  State<ReportScreen> createState() => _ReportScreenState();
}

class _ReportScreenState extends State<ReportScreen> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  
  // Toggle states
  bool _isPerBulan = true;
  
  // Filters
  DateTime _selectedMonth = DateTime.now();
  DateTime? _startDate;
  DateTime? _endDate;

  @override
  void initState() {
    super.initState();
    // Default rentang tanggal to last 7 days if switched
    _endDate = DateTime.now();
    _startDate = DateTime.now().subtract(const Duration(days: 6));
  }

  Future<void> _selectDate(BuildContext context, bool isStart) async {
    final initialDate = isStart 
        ? (_startDate ?? DateTime.now()) 
        : (_endDate ?? DateTime.now());
    
    final picked = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
      builder: (context, child) {
        return Theme(
          data: ThemeData.dark().copyWith(
            colorScheme: const ColorScheme.dark(
              primary: AppColors.primary,
              onPrimary: Colors.black,
              surface: AppColors.surface,
              onSurface: AppColors.textPrimary,
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      setState(() {
        if (isStart) {
          _startDate = picked;
          if (_endDate != null && _startDate!.isAfter(_endDate!)) {
            _endDate = _startDate; // Ensure valid range
          }
        } else {
          _endDate = picked;
          if (_startDate != null && _endDate!.isBefore(_startDate!)) {
            _startDate = _endDate; // Ensure valid range
          }
        }
      });
    }
  }

  Future<void> _selectMonth(BuildContext context) async {
    DateTime tempDate = _selectedMonth;
    await showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: AppColors.surfaceVariant,
          title: Text('Pilih Tahun', style: AppTextStyles.subtitle),
          content: SizedBox(
            width: double.maxFinite,
            height: 250,
            child: YearPicker(
              firstDate: DateTime(2020),
              lastDate: DateTime.now().add(const Duration(days: 365)),
              selectedDate: tempDate,
              onChanged: (DateTime dateTime) {
                Navigator.pop(context);
                _showMonthGridDialog(dateTime.year);
              },
            ),
          ),
        );
      }
    );
  }

  Future<void> _showMonthGridDialog(int year) async {
    final months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun',
      'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des'
    ];
    
    await showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: AppColors.surfaceVariant,
          title: Text('Bulan (Tahun $year)', style: AppTextStyles.subtitle),
          content: SizedBox(
            width: double.maxFinite,
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: List.generate(12, (index) {
                return InkWell(
                  onTap: () {
                    setState(() {
                      _selectedMonth = DateTime(year, index + 1, 1);
                    });
                    Navigator.pop(context);
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Text(months[index], style: AppTextStyles.body),
                  ),
                );
              }),
            ),
          ),
        );
      }
    );
  }

  @override
  Widget build(BuildContext context) {
    final posProvider = Provider.of<PosProvider>(context);
    final currencyFormat = NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0);
    final dateFormat = DateFormat('dd/MM/yyyy', 'id_ID');
    final displayMonthFormat = DateFormat('MMMM yyyy', 'id_ID');
    final shortDateFormat = DateFormat('d MMMM', 'id_ID');

    // Filter Data
    List<OrderModel> currentOrders = [];
    DateTime chartStart;
    DateTime chartEnd;

    if (_isPerBulan) {
      currentOrders = posProvider.getOrdersByMonth(_selectedMonth);
      // For charting a month, we show all days in that month
      chartStart = DateTime(_selectedMonth.year, _selectedMonth.month, 1);
      chartEnd = DateTime(_selectedMonth.year, _selectedMonth.month + 1, 0); // Last day of month
    } else {
      if (_startDate != null && _endDate != null) {
        currentOrders = posProvider.getOrdersByDateRange(_startDate!, _endDate!);
        chartStart = _startDate!;
        chartEnd = _endDate!;
      } else {
        chartStart = DateTime.now();
        chartEnd = DateTime.now();
      }
    }

    // Calculations
    final totalSales = posProvider.getTotalSalesFrom(currentOrders);
    final totalOrders = currentOrders.length;
    final cashSales = posProvider.getCashSalesFrom(currentOrders);
    final qrisSales = posProvider.getQrisSalesFrom(currentOrders);

    // Chart Data & Table Data
    final dailyData = posProvider.getDailyDetailsFrom(currentOrders, chartStart, chartEnd);
    final chartKeys = dailyData.keys.toList(); // e.g. ['1/8', '2/8', ...]
    
    // Sort keys based on date (they might be out of order if generated as strings)
    chartKeys.sort((a, b) {
      final dateA = dailyData[a]!['dateObj'] as DateTime;
      final dateB = dailyData[b]!['dateObj'] as DateTime;
      return dateA.compareTo(dateB);
    });

    double maxChartVal = 100000;
    for (var key in chartKeys) {
      final val = dailyData[key]!['totalAmount'] as double;
      if (val > maxChartVal) maxChartVal = val;
    }
    maxChartVal = (maxChartVal / 50000).ceil() * 50000.0;
    if (maxChartVal == 0) maxChartVal = 100000.0;
    
    // If we have too many days (like a full month), only show some labels on X axis
    final int labelInterval = (chartKeys.length > 15) ? (chartKeys.length ~/ 5) : 1;

    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: AppColors.background,
      drawer: const AppDrawer(activeRoute: '/reports'),
      appBar: AppBar(
        title: const Text('Laporan Keuangan'),
        leading: IconButton(
          icon: const Icon(Iconsax.menu_1_copy),
          onPressed: () => _scaffoldKey.currentState?.openDrawer(),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Row 1: Toggle Buttons
            Row(
              children: [
                Expanded(
                  child: InkWell(
                    onTap: () => setState(() => _isPerBulan = true),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      decoration: BoxDecoration(
                        color: _isPerBulan ? AppColors.primary : AppColors.surface, 
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: _isPerBulan ? AppColors.primary : AppColors.border),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        'Per Bulan',
                        style: AppTextStyles.body.copyWith(
                          fontWeight: FontWeight.bold,
                          color: _isPerBulan ? Colors.black : AppColors.textSecondary,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: InkWell(
                    onTap: () => setState(() => _isPerBulan = false),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      decoration: BoxDecoration(
                        color: !_isPerBulan ? AppColors.primary : AppColors.surface,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: !_isPerBulan ? AppColors.primary : AppColors.border),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        'Rentang Tanggal',
                        style: AppTextStyles.body.copyWith(
                          fontWeight: FontWeight.bold,
                          color: !_isPerBulan ? Colors.black : AppColors.textSecondary,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Filter Inputs
            if (_isPerBulan)
              InkWell(
                onTap: () => _selectMonth(context),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceVariant, 
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        displayMonthFormat.format(_selectedMonth),
                        style: AppTextStyles.body.copyWith(fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                      ),
                      const SizedBox(width: 8),
                      const Icon(Icons.arrow_drop_down, color: AppColors.textPrimary, size: 20),
                    ],
                  ),
                ),
              )
            else
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Dari', style: AppTextStyles.caption.copyWith(color: AppColors.textSecondary)),
                        const SizedBox(height: 4),
                        InkWell(
                          onTap: () => _selectDate(context, true),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                            decoration: BoxDecoration(
                              color: AppColors.surface,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: AppColors.border),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  _startDate != null ? dateFormat.format(_startDate!) : 'dd/mm/yyyy',
                                  style: AppTextStyles.body,
                                ),
                                const Icon(Icons.calendar_today, size: 16, color: AppColors.textPrimary),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Sampai', style: AppTextStyles.caption.copyWith(color: AppColors.textSecondary)),
                        const SizedBox(height: 4),
                        InkWell(
                          onTap: () => _selectDate(context, false),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                            decoration: BoxDecoration(
                              color: AppColors.surface,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: AppColors.border),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  _endDate != null ? dateFormat.format(_endDate!) : 'dd/mm/yyyy',
                                  style: AppTextStyles.body,
                                ),
                                const Icon(Icons.calendar_today, size: 16, color: AppColors.textPrimary),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            
            const SizedBox(height: 24),

            // Summary Cards Grid
            Row(
              children: [
                Expanded(
                  child: _buildStatCard('Total Pendapatan', currencyFormat.format(totalSales), isBig: true),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildStatCard('Total Transaksi', '$totalOrders order', isBig: true),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _buildStatCard('💵 Cash', currencyFormat.format(cashSales), iconColor: AppColors.textPrimary),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildStatCard('📱 QRIS', currencyFormat.format(qrisSales), iconColor: AppColors.textPrimary),
                ),
              ],
            ),
            
            const SizedBox(height: 24),

            // Bar Chart Section
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'GRAFIK PENDAPATAN',
                        style: AppTextStyles.caption.copyWith(
                          fontWeight: FontWeight.bold,
                          color: AppColors.textSecondary,
                          letterSpacing: 1.2,
                        ),
                      ),
                      if (chartKeys.isNotEmpty)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: AppColors.surfaceVariant,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: AppColors.border),
                          ),
                          child: Text(
                            '${chartKeys.length} hari',
                            style: AppTextStyles.caption.copyWith(color: AppColors.textPrimary, fontWeight: FontWeight.bold),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  if (_isPerBulan)
                    Text(displayMonthFormat.format(_selectedMonth), style: AppTextStyles.bodySmall.copyWith(color: AppColors.textSecondary))
                  else
                    Text(
                      (_startDate != null && _endDate != null) ? '${shortDateFormat.format(_startDate!)} - ${shortDateFormat.format(_endDate!)}' : 'Pilih rentang',
                      style: AppTextStyles.bodySmall.copyWith(color: AppColors.textSecondary),
                    ),
                  
                  const SizedBox(height: 24),
                  
                  if (chartKeys.isEmpty || totalSales == 0)
                    Container(
                      height: 180,
                      alignment: Alignment.center,
                      child: Text('Belum ada transaksi pada rentang tanggal ini.', style: AppTextStyles.bodySmall.copyWith(color: AppColors.textHint)),
                    )
                  else
                    SizedBox(
                      height: 200,
                      child: BarChart(
                        BarChartData(
                          alignment: BarChartAlignment.spaceAround,
                          maxY: maxChartVal,
                          barTouchData: BarTouchData(
                            touchTooltipData: BarTouchTooltipData(
                              getTooltipColor: (_) => AppColors.surfaceVariant,
                              getTooltipItem: (group, groupIndex, rod, rodIndex) {
                                return BarTooltipItem(
                                  currencyFormat.format(rod.toY),
                                  const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12),
                                );
                              },
                            ),
                          ),
                          titlesData: FlTitlesData(
                            show: true,
                            bottomTitles: AxisTitles(
                              sideTitles: SideTitles(
                                showTitles: true,
                                reservedSize: 28,
                                getTitlesWidget: (value, meta) {
                                  final int index = value.toInt();
                                  if (index >= 0 && index < chartKeys.length) {
                                    if (index % labelInterval == 0) {
                                      final dateObj = dailyData[chartKeys[index]]!['dateObj'] as DateTime;
                                      return Padding(
                                        padding: const EdgeInsets.only(top: 8.0),
                                        child: Text('${dateObj.day}', style: AppTextStyles.caption.copyWith(color: AppColors.textSecondary)),
                                      );
                                    }
                                  }
                                  return const SizedBox.shrink();
                                },
                              ),
                            ),
                            leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                            rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                            topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                          ),
                          gridData: FlGridData(
                            show: true,
                            drawVerticalLine: false,
                            horizontalInterval: maxChartVal / 4 > 0 ? maxChartVal / 4 : 1,
                            getDrawingHorizontalLine: (value) => FlLine(color: AppColors.border, strokeWidth: 1, dashArray: [4, 4]),
                          ),
                          borderData: FlBorderData(show: false),
                          barGroups: List.generate(chartKeys.length, (index) {
                            final key = chartKeys[index];
                            final val = dailyData[key]!['totalAmount'] as double;
                            return BarChartGroupData(
                              x: index,
                              barRods: [
                                BarChartRodData(
                                  toY: val,
                                  width: _isPerBulan ? 8 : 16, // Adjust width based on density
                                  gradient: const LinearGradient(
                                    colors: [AppColors.secondary, AppColors.primary], 
                                    begin: Alignment.bottomCenter,
                                    end: Alignment.topCenter,
                                  ),
                                  borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
                                  backDrawRodData: BackgroundBarChartRodData(
                                    show: true,
                                    toY: maxChartVal,
                                    color: AppColors.surfaceVariant.withOpacity(0.5),
                                  ),
                                ),
                              ],
                            );
                          }),
                        ),
                      ),
                    ),
                ],
              ),
            ),

            const SizedBox(height: 24),
            
            // Detail Harian Table
            Text(
              'DETAIL HARIAN',
              style: AppTextStyles.caption.copyWith(
                fontWeight: FontWeight.bold,
                color: AppColors.textSecondary,
                letterSpacing: 1.2,
              ),
            ),
            const SizedBox(height: 12),
            Container(
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                children: [
                  // Table Header
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    decoration: const BoxDecoration(
                      color: AppColors.surfaceVariant,
                      borderRadius: BorderRadius.vertical(top: Radius.circular(12)),
                    ),
                    child: Row(
                      children: [
                        Expanded(flex: 3, child: Text('Tanggal', style: AppTextStyles.caption.copyWith(fontWeight: FontWeight.bold, color: AppColors.textSecondary))),
                        Expanded(flex: 2, child: Text('Order', style: AppTextStyles.caption.copyWith(fontWeight: FontWeight.bold, color: AppColors.textSecondary))),
                        Expanded(flex: 3, child: Text('Cash', style: AppTextStyles.caption.copyWith(fontWeight: FontWeight.bold, color: AppColors.textSecondary))),
                        Expanded(flex: 3, child: Text('Total', textAlign: TextAlign.right, style: AppTextStyles.caption.copyWith(fontWeight: FontWeight.bold, color: AppColors.textSecondary))),
                      ],
                    ),
                  ),
                  
                  // Table Body
                  if (chartKeys.isEmpty || totalOrders == 0)
                    Padding(
                      padding: const EdgeInsets.all(24.0),
                      child: Text('Belum ada transaksi pada rentang tanggal ini.', style: AppTextStyles.bodySmall.copyWith(color: AppColors.textHint)),
                    )
                  else
                    ListView.separated(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: chartKeys.reversed.length, // Reverse to show latest first
                      separatorBuilder: (_, __) => const Divider(height: 1, color: AppColors.border),
                      itemBuilder: (context, index) {
                        final key = chartKeys.reversed.elementAt(index);
                        final dayData = dailyData[key]!;
                        final dateObj = dayData['dateObj'] as DateTime;
                        final orderCount = dayData['orderCount'] as int;
                        
                        // Skip empty days in the table
                        if (orderCount == 0) return const SizedBox.shrink();

                        final cashAmount = dayData['cashAmount'] as double;
                        final totAmount = dayData['totalAmount'] as double;

                        return Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                          child: Row(
                            children: [
                              Expanded(flex: 3, child: Text('${dateObj.day} ${DateFormat('MMM').format(dateObj)}', style: AppTextStyles.bodySmall.copyWith(fontWeight: FontWeight.bold))),
                              Expanded(flex: 2, child: Text('$orderCount', style: AppTextStyles.bodySmall)),
                              Expanded(flex: 3, child: Text(currencyFormat.format(cashAmount).replaceAll('Rp ', ''), style: AppTextStyles.bodySmall.copyWith(color: AppColors.textPrimary))),
                              Expanded(flex: 3, child: Text(currencyFormat.format(totAmount), textAlign: TextAlign.right, style: AppTextStyles.bodySmall.copyWith(fontWeight: FontWeight.bold, color: AppColors.primary))),
                            ],
                          ),
                        );
                      },
                    ),
                ],
              ),
            ),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  Widget _buildStatCard(String title, String value, {bool isBig = false, Color? iconColor}) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: AppTextStyles.caption.copyWith(color: AppColors.textSecondary),
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: isBig 
                ? AppTextStyles.heading3.copyWith(fontWeight: FontWeight.bold, color: AppColors.textPrimary)
                : AppTextStyles.subtitle.copyWith(fontWeight: FontWeight.bold, color: AppColors.textPrimary),
          ),
        ],
      ),
    );
  }
}
