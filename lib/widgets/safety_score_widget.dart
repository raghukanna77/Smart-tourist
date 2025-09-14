import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:glassmorphism/glassmorphism.dart';
import '../models/safety_metrics.dart';
import '../services/haptic_service.dart';

class SafetyScoreWidget extends StatefulWidget {
  final SafetyMetrics metrics;

  const SafetyScoreWidget({
    Key? key,
    required this.metrics,
  }) : super(key: key);

  @override
  State<SafetyScoreWidget> createState() => _SafetyScoreWidgetState();
}

class _SafetyScoreWidgetState extends State<SafetyScoreWidget>
    with TickerProviderStateMixin {
  late AnimationController _progressController;
  late AnimationController _pulseController;
  late Animation<double> _progressAnimation;
  
  final HapticService _hapticService = HapticService();

  @override
  void initState() {
    super.initState();
    _initializeAnimations();
  }

  void _initializeAnimations() {
    _progressController = AnimationController(
      duration: const Duration(milliseconds: 2000),
      vsync: this,
    );

    _pulseController = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    )..repeat(reverse: true);

    _progressAnimation = Tween<double>(
      begin: 0.0,
      end: widget.metrics.overallScore / 100.0,
    ).animate(CurvedAnimation(
      parent: _progressController,
      curve: Curves.elasticOut,
    ));

    _progressController.forward();
  }

  @override
  void dispose() {
    _progressController.dispose();
    _pulseController.dispose();
    super.dispose();
  }

  Color get _scoreColor {
    final score = widget.metrics.overallScore;
    if (score >= 80) return Colors.green;
    if (score >= 60) return Colors.orange;
    return Colors.red;
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        HapticService.lightImpact();
        _showDetailedMetrics();
      },
      child: Row(
        children: [
          Expanded(
            flex: 2,
            child: _buildScoreCircle(),
          ),
          Expanded(
            flex: 3,
            child: _buildMetricsBreakdown(),
          ),
        ],
      ),
    );
  }

  Widget _buildScoreCircle() {
    return Center(
      child: AnimatedBuilder(
        animation: _progressAnimation,
        builder: (context, child) {
          return Stack(
            alignment: Alignment.center,
            children: [
              // Outer glow effect
              AnimatedBuilder(
                animation: _pulseController,
                builder: (context, child) {
                  return Container(
                    width: 140 + (_pulseController.value * 10),
                    height: 140 + (_pulseController.value * 10),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: _scoreColor.withOpacity(0.3),
                          blurRadius: 20 + (_pulseController.value * 10),
                          spreadRadius: 5,
                        ),
                      ],
                    ),
                  );
                },
              ),
              
              // Main circle
              SizedBox(
                width: 120,
                height: 120,
                child: CircularProgressIndicator(
                  value: _progressAnimation.value,
                  strokeWidth: 8,
                  backgroundColor: Colors.white.withOpacity(0.1),
                  valueColor: AlwaysStoppedAnimation<Color>(_scoreColor),
                ),
              ),
              
              // Score text
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '${widget.metrics.overallScore}',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 36,
                      fontWeight: FontWeight.bold,
                      fontFamily: 'Poppins',
                    ),
                  ).animate().fadeIn(delay: 1000.ms).scale(),
                  Text(
                    'SAFETY SCORE',
                    style: TextStyle(
                      color: Colors.white70,
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 1.2,
                      fontFamily: 'Inter',
                    ),
                  ).animate().fadeIn(delay: 1200.ms),
                ],
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildMetricsBreakdown() {
    return Padding(
      padding: const EdgeInsets.only(left: 20, right: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          _buildMetricItem(
            'Location Safety',
            widget.metrics.locationSafety,
            Icons.location_on,
            0,
          ),
          SizedBox(height: 12),
          _buildMetricItem(
            'Crowd Analysis',
            widget.metrics.crowdDensity,
            Icons.people,
            200,
          ),
          SizedBox(height: 12),
          _buildMetricItem(
            'Weather Risk',
            widget.metrics.weatherRisk,
            Icons.cloud,
            400,
          ),
          SizedBox(height: 12),
          _buildMetricItem(
            'AI Threat Level',
            widget.metrics.threatLevel,
            Icons.psychology,
            600,
          ),
        ],
      ),
    );
  }

  Widget _buildMetricItem(
    String label,
    int value,
    IconData icon,
    int delayMs,
  ) {
    final Color color = value >= 80
        ? Colors.green
        : value >= 60
            ? Colors.orange
            : Colors.red;

    return Row(
      children: [
        Icon(
          icon,
          color: color,
          size: 16,
        ),
        SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: 12,
                  fontFamily: 'Inter',
                ),
              ),
              SizedBox(height: 2),
              LinearProgressIndicator(
                value: value / 100.0,
                backgroundColor: Colors.white.withOpacity(0.1),
                valueColor: AlwaysStoppedAnimation<Color>(color),
                minHeight: 4,
              ),
            ],
          ),
        ),
        SizedBox(width: 8),
        Text(
          '$value%',
          style: TextStyle(
            color: color,
            fontSize: 12,
            fontWeight: FontWeight.bold,
            fontFamily: 'Inter',
          ),
        ),
      ],
    ).animate().fadeIn(
      delay: Duration(milliseconds: delayMs),
      duration: 600.ms,
    ).slideX(begin: 0.3);
  }

  void _showDetailedMetrics() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => DetailedMetricsModal(metrics: widget.metrics),
    );
  }
}

class DetailedMetricsModal extends StatefulWidget {
  final SafetyMetrics metrics;

  const DetailedMetricsModal({Key? key, required this.metrics}) : super(key: key);

  @override
  State<DetailedMetricsModal> createState() => _DetailedMetricsModalState();
}

class _DetailedMetricsModalState extends State<DetailedMetricsModal>
    with TickerProviderStateMixin {
  late AnimationController _slideController;
  late Animation<Offset> _slideAnimation;

  @override
  void initState() {
    super.initState();
    _slideController = AnimationController(
      duration: const Duration(milliseconds: 600),
      vsync: this,
    );

    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 1),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _slideController,
      curve: Curves.easeOutCubic,
    ));

    _slideController.forward();
  }

  @override
  void dispose() {
    _slideController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SlideTransition(
      position: _slideAnimation,
      child: Container(
        height: MediaQuery.of(context).size.height * 0.8,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: GlassmorphicContainer(
          width: double.infinity,
          height: double.infinity,
          borderRadius: 24,
          blur: 20,
          alignment: Alignment.topCenter,
          border: 2,
          linearGradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Colors.white.withOpacity(0.1),
              Colors.white.withOpacity(0.05),
            ],
          ),
          borderGradient: LinearGradient(
            colors: [
              Colors.white.withOpacity(0.2),
              Colors.white.withOpacity(0.1),
            ],
          ),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Handle bar
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.3),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                SizedBox(height: 24),
                
                // Header
                Row(
                  children: [
                    Icon(
                      Icons.analytics,
                      color: Colors.white,
                      size: 28,
                    ),
                    SizedBox(width: 12),
                    Text(
                      'Detailed Safety Analysis',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        fontFamily: 'Poppins',
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 32),

                // Safety Chart
                Expanded(
                  child: _buildSafetyChart(),
                ),

                SizedBox(height: 24),

                // AI Recommendations
                _buildAIRecommendations(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSafetyChart() {
    return Container(
      padding: EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: Colors.white.withOpacity(0.2),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Safety Metrics Breakdown',
            style: TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.bold,
              fontFamily: 'Poppins',
            ),
          ),
          SizedBox(height: 20),
          Expanded(
            child: BarChart(
              BarChartData(
                alignment: BarChartAlignment.spaceAround,
                maxY: 100,
                barTouchData: BarTouchData(enabled: false),
                titlesData: FlTitlesData(
                  show: true,
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      getTitlesWidget: (value, meta) {
                        const titles = ['Location', 'Crowd', 'Weather', 'AI'];
                        return Text(
                          titles[value.toInt()],
                          style: TextStyle(
                            color: Colors.white70,
                            fontSize: 12,
                          ),
                        );
                      },
                    ),
                  ),
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  topTitles: AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  rightTitles: AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                ),
                borderData: FlBorderData(show: false),
                barGroups: [
                  _buildBarGroup(0, widget.metrics.locationSafety.toDouble()),
                  _buildBarGroup(1, widget.metrics.crowdDensity.toDouble()),
                  _buildBarGroup(2, widget.metrics.weatherRisk.toDouble()),
                  _buildBarGroup(3, widget.metrics.threatLevel.toDouble()),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  BarChartGroupData _buildBarGroup(int x, double value) {
    final Color color = value >= 80
        ? Colors.green
        : value >= 60
            ? Colors.orange
            : Colors.red;

    return BarChartGroupData(
      x: x,
      barRods: [
        BarChartRodData(
          toY: value,
          color: color,
          width: 20,
          borderRadius: BorderRadius.circular(4),
        ),
      ],
    );
  }

  Widget _buildAIRecommendations() {
    return Container(
      padding: EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.purple.withOpacity(0.1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: Colors.purple.withOpacity(0.3),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.psychology,
                color: Colors.purple.shade200,
                size: 20,
              ),
              SizedBox(width: 8),
              Text(
                'AI Safety Recommendations',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  fontFamily: 'Poppins',
                ),
              ),
            ],
          ),
          SizedBox(height: 12),
          ...widget.metrics.recommendations.map(
            (recommendation) => Padding(
              padding: EdgeInsets.only(bottom: 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.circle,
                    color: Colors.purple.shade200,
                    size: 8,
                  ),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      recommendation,
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 14,
                        fontFamily: 'Inter',
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
