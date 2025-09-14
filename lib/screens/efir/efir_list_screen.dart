import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/efir.dart';
import '../../services/efir_service.dart';
import '../../utils/constants.dart';
import 'efir_submission_screen.dart';
import 'efir_details_screen.dart';

class EFIRListScreen extends StatefulWidget {
  const EFIRListScreen({super.key});

  @override
  State<EFIRListScreen> createState() => _EFIRListScreenState();
}

class _EFIRListScreenState extends State<EFIRListScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<EFIRService>(context, listen: false).loadUserFIRs();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<EFIR> _filterFIRs(List<EFIR> firs) {
    if (_searchQuery.isEmpty) return firs;
    
    return firs.where((fir) {
      return fir.firNumber.toLowerCase().contains(_searchQuery.toLowerCase()) ||
             fir.incidentType.toLowerCase().contains(_searchQuery.toLowerCase()) ||
             fir.description.toLowerCase().contains(_searchQuery.toLowerCase());
    }).toList();
  }

  Color _getStatusColor(EFIRStatus status) {
    switch (status) {
      case EFIRStatus.submitted:
        return Colors.blue;
      case EFIRStatus.underReview:
        return Colors.orange;
      case EFIRStatus.investigating:
        return Colors.purple;
      case EFIRStatus.resolved:
        return Colors.green;
      case EFIRStatus.closed:
        return Colors.grey;
      case EFIRStatus.rejected:
        return Colors.red;
    }
  }

  String _getStatusText(EFIRStatus status) {
    switch (status) {
      case EFIRStatus.submitted:
        return 'Submitted';
      case EFIRStatus.underReview:
        return 'Under Review';
      case EFIRStatus.investigating:
        return 'Investigating';
      case EFIRStatus.resolved:
        return 'Resolved';
      case EFIRStatus.closed:
        return 'Closed';
      case EFIRStatus.rejected:
        return 'Rejected';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('My E-FIRs'),
        backgroundColor: AppColors.primaryColor,
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.search),
            onPressed: () {
              showSearch(
                context: context,
                delegate: FIRSearchDelegate(),
              );
            },
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => const EFIRSubmissionScreen(),
            ),
          );
        },
        icon: const Icon(Icons.add),
        label: const Text('New FIR'),
        backgroundColor: AppColors.primaryColor,
      ),
      body: Consumer<EFIRService>(
        builder: (context, efirService, child) {
          if (efirService.isLoading) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          if (efirService.error.isNotEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.error_outline,
                    size: 64,
                    color: Colors.red.shade300,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Error loading FIRs',
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    efirService.error,
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.grey.shade600),
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () => efirService.loadUserFIRs(),
                    child: const Text('Retry'),
                  ),
                ],
              ),
            );
          }

          final firs = _filterFIRs(efirService.userFIRs);

          if (firs.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.description_outlined,
                    size: 64,
                    color: Colors.grey.shade400,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'No FIRs Found',
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _searchQuery.isEmpty
                        ? 'You haven\'t submitted any FIRs yet'
                        : 'No FIRs match your search',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.grey.shade600),
                  ),
                  const SizedBox(height: 16),
                  if (_searchQuery.isEmpty)
                    ElevatedButton.icon(
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const EFIRSubmissionScreen(),
                          ),
                        );
                      },
                      icon: const Icon(Icons.add),
                      label: const Text('Submit First FIR'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primaryColor,
                        foregroundColor: Colors.white,
                      ),
                    ),
                ],
              ),
            );
          }

          return Column(
            children: [
              // Search bar
              Container(
                padding: const EdgeInsets.all(16),
                child: TextField(
                  controller: _searchController,
                  decoration: const InputDecoration(
                    hintText: 'Search by FIR number, type, or description...',
                    prefixIcon: Icon(Icons.search),
                    border: OutlineInputBorder(),
                    contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  ),
                  onChanged: (value) {
                    setState(() {
                      _searchQuery = value;
                    });
                  },
                ),
              ),
              
              // FIR Statistics
              if (_searchQuery.isEmpty)
                FutureBuilder<Map<String, int>>(
                  future: efirService.getFIRStatistics(),
                  builder: (context, snapshot) {
                    if (snapshot.hasData) {
                      final stats = snapshot.data!;
                      return Container(
                        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.blue.shade50,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: Colors.blue.shade200),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceAround,
                          children: [
                            _buildStatItem('Total', stats['total'] ?? 0, Colors.blue),
                            _buildStatItem('Resolved', stats['resolved'] ?? 0, Colors.green),
                            _buildStatItem('Pending', 
                                (stats['submitted'] ?? 0) + 
                                (stats['underReview'] ?? 0) + 
                                (stats['investigating'] ?? 0), 
                                Colors.orange),
                          ],
                        ),
                      );
                    }
                    return const SizedBox.shrink();
                  },
                ),

              // FIR List
              Expanded(
                child: RefreshIndicator(
                  onRefresh: () => efirService.loadUserFIRs(),
                  child: ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: firs.length,
                    itemBuilder: (context, index) {
                      final fir = firs[index];
                      return _buildFIRCard(fir);
                    },
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildStatItem(String label, int value, Color color) {
    return Column(
      children: [
        Text(
          value.toString(),
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: color.withOpacity(0.8),
          ),
        ),
      ],
    );
  }

  Widget _buildFIRCard(EFIR fir) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => EFIRDetailsScreen(fir: fir),
            ),
          );
        },
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header row
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      fir.firNumber,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: _getStatusColor(fir.status).withOpacity(0.1),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: _getStatusColor(fir.status).withOpacity(0.3),
                      ),
                    ),
                    child: Text(
                      _getStatusText(fir.status),
                      style: TextStyle(
                        color: _getStatusColor(fir.status),
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              
              // Incident type and date
              Row(
                children: [
                  Icon(
                    Icons.category,
                    size: 16,
                    color: Colors.grey.shade600,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    fir.incidentType,
                    style: TextStyle(
                      color: Colors.grey.shade700,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const Spacer(),
                  Icon(
                    Icons.calendar_today,
                    size: 16,
                    color: Colors.grey.shade600,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    '${fir.incidentDateTime.day}/${fir.incidentDateTime.month}/${fir.incidentDateTime.year}',
                    style: TextStyle(
                      color: Colors.grey.shade600,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              
              // Description preview
              Text(
                fir.description,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: Colors.grey.shade700,
                  fontSize: 14,
                ),
              ),
              const SizedBox(height: 8),
              
              // Location
              Row(
                children: [
                  Icon(
                    Icons.location_on,
                    size: 16,
                    color: Colors.grey.shade600,
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      fir.location,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Colors.grey.shade600,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ),
              
              // Updates indicator
              if (fir.updates.isNotEmpty) ...[
                const SizedBox(height: 8),
                Row(
                  children: [
                    Icon(
                      Icons.update,
                      size: 16,
                      color: Colors.green.shade600,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      '${fir.updates.length} update(s) available',
                      style: TextStyle(
                        color: Colors.green.shade600,
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class FIRSearchDelegate extends SearchDelegate<String> {
  @override
  List<Widget> buildActions(BuildContext context) {
    return [
      IconButton(
        icon: const Icon(Icons.clear),
        onPressed: () => query = '',
      ),
    ];
  }

  @override
  Widget buildLeading(BuildContext context) {
    return IconButton(
      icon: const Icon(Icons.arrow_back),
      onPressed: () => close(context, ''),
    );
  }

  @override
  Widget buildResults(BuildContext context) {
    return _buildSearchResults(context);
  }

  @override
  Widget buildSuggestions(BuildContext context) {
    return _buildSearchResults(context);
  }

  Widget _buildSearchResults(BuildContext context) {
    return Consumer<EFIRService>(
      builder: (context, efirService, child) {
        final firs = efirService.userFIRs.where((fir) {
          return fir.firNumber.toLowerCase().contains(query.toLowerCase()) ||
                 fir.incidentType.toLowerCase().contains(query.toLowerCase()) ||
                 fir.description.toLowerCase().contains(query.toLowerCase());
        }).toList();

        if (firs.isEmpty) {
          return const Center(
            child: Text('No FIRs found'),
          );
        }

        return ListView.builder(
          itemCount: firs.length,
          itemBuilder: (context, index) {
            final fir = firs[index];
            return ListTile(
              title: Text(fir.firNumber),
              subtitle: Text(fir.incidentType),
              onTap: () {
                close(context, fir.firNumber);
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => EFIRDetailsScreen(fir: fir),
                  ),
                );
              },
            );
          },
        );
      },
    );
  }
}
