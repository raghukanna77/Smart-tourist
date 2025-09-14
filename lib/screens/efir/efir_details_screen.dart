import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../models/efir.dart';
import '../../utils/constants.dart';

class EFIRDetailsScreen extends StatefulWidget {
  final EFIR fir;

  const EFIRDetailsScreen({
    super.key,
    required this.fir,
  });

  @override
  State<EFIRDetailsScreen> createState() => _EFIRDetailsScreenState();
}

class _EFIRDetailsScreenState extends State<EFIRDetailsScreen> {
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

  void _copyToClipboard(String text) {
    Clipboard.setData(ClipboardData(text: text));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Copied to clipboard')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('FIR Details'),
        backgroundColor: AppColors.primaryColor,
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          PopupMenuButton<String>(
            onSelected: (value) {
              switch (value) {
                case 'copy_fir':
                  _copyToClipboard(widget.fir.firNumber);
                  break;
                case 'share':
                  // Implement sharing functionality
                  break;
              }
            },
            itemBuilder: (context) => [
              const PopupMenuItem(
                value: 'copy_fir',
                child: Row(
                  children: [
                    Icon(Icons.copy),
                    SizedBox(width: 8),
                    Text('Copy FIR Number'),
                  ],
                ),
              ),
              const PopupMenuItem(
                value: 'share',
                child: Row(
                  children: [
                    Icon(Icons.share),
                    SizedBox(width: 8),
                    Text('Share'),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Status Banner
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: _getStatusColor(widget.fir.status).withOpacity(0.1),
                border: Border(
                  bottom: BorderSide(
                    color: _getStatusColor(widget.fir.status).withOpacity(0.3),
                  ),
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.info_outline,
                    color: _getStatusColor(widget.fir.status),
                    size: 24,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Status: ${_getStatusText(widget.fir.status)}',
                          style: TextStyle(
                            color: _getStatusColor(widget.fir.status),
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                        if (widget.fir.assignedOfficer.isNotEmpty)
                          Text(
                            'Assigned Officer: ${widget.fir.assignedOfficer}',
                            style: TextStyle(
                              color: _getStatusColor(widget.fir.status),
                              fontSize: 12,
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // FIR Number Card
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text(
                                'FIR Number',
                                style: TextStyle(
                                  fontSize: 14,
                                  color: Colors.grey,
                                ),
                              ),
                              IconButton(
                                icon: const Icon(Icons.copy, size: 20),
                                onPressed: () => _copyToClipboard(widget.fir.firNumber),
                              ),
                            ],
                          ),
                          Text(
                            widget.fir.firNumber,
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              const Icon(Icons.location_city, size: 16),
                              const SizedBox(width: 4),
                              Text(
                                'Station: ${widget.fir.stationCode}',
                                style: const TextStyle(color: Colors.grey),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 16),

                  // Incident Details
                  _buildSectionHeader('Incident Details'),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildDetailRow('Type', widget.fir.incidentType),
                          const SizedBox(height: 12),
                          _buildDetailRow(
                            'Date & Time',
                            '${widget.fir.incidentDateTime.day}/${widget.fir.incidentDateTime.month}/${widget.fir.incidentDateTime.year} '
                            '${widget.fir.incidentDateTime.hour.toString().padLeft(2, '0')}:'
                            '${widget.fir.incidentDateTime.minute.toString().padLeft(2, '0')}',
                          ),
                          const SizedBox(height: 12),
                          _buildDetailRow('Location', widget.fir.location),
                          const SizedBox(height: 12),
                          const Text(
                            'Description',
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 14,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            widget.fir.description,
                            style: const TextStyle(fontSize: 14),
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 16),

                  // Reporter Details
                  _buildSectionHeader('Reporter Details'),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildDetailRow('Name', widget.fir.touristName),
                          const SizedBox(height: 12),
                          _buildDetailRow('Phone', widget.fir.touristPhone),
                          const SizedBox(height: 12),
                          _buildDetailRow(
                            'Reported On',
                            '${widget.fir.reportedDateTime.day}/${widget.fir.reportedDateTime.month}/${widget.fir.reportedDateTime.year} '
                            '${widget.fir.reportedDateTime.hour.toString().padLeft(2, '0')}:'
                            '${widget.fir.reportedDateTime.minute.toString().padLeft(2, '0')}',
                          ),
                        ],
                      ),
                    ),
                  ),

                  // Attachments
                  if (widget.fir.attachments.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    _buildSectionHeader('Attachments'),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${widget.fir.attachments.length} file(s) attached',
                              style: const TextStyle(fontWeight: FontWeight.w500),
                            ),
                            const SizedBox(height: 8),
                            ...widget.fir.attachments.map((attachment) => 
                              ListTile(
                                leading: const Icon(Icons.attachment),
                                title: Text(attachment.split('/').last),
                                trailing: const Icon(Icons.download),
                                onTap: () {
                                  // Implement download functionality
                                },
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],

                  const SizedBox(height: 16),

                  // Updates Timeline
                  _buildSectionHeader('Updates & Timeline'),
                  if (widget.fir.updates.isEmpty)
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Row(
                          children: [
                            Icon(Icons.info_outline, color: Colors.grey.shade600),
                            const SizedBox(width: 12),
                            const Expanded(
                              child: Text(
                                'No updates available yet. You will be notified when there are updates on your case.',
                                style: TextStyle(color: Colors.grey),
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                  else
                    ...widget.fir.updates.map((update) => _buildUpdateCard(update)),

                  const SizedBox(height: 32),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 80,
          child: Text(
            label,
            style: const TextStyle(
              fontWeight: FontWeight.w600,
              fontSize: 14,
            ),
          ),
        ),
        const Text(': '),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(fontSize: 14),
          ),
        ),
      ],
    );
  }

  Widget _buildUpdateCard(EFIRUpdate update) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: _getStatusColor(update.newStatus).withOpacity(0.1),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: _getStatusColor(update.newStatus).withOpacity(0.3),
                        ),
                      ),
                      child: Text(
                        _getStatusText(update.newStatus),
                        style: TextStyle(
                          color: _getStatusColor(update.newStatus),
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
                Text(
                  '${update.timestamp.day}/${update.timestamp.month}/${update.timestamp.year}',
                  style: const TextStyle(
                    color: Colors.grey,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              update.message,
              style: const TextStyle(fontSize: 14),
            ),
            if (update.officerName.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                'Updated by: ${update.officerName}',
                style: const TextStyle(
                  color: Colors.grey,
                  fontSize: 12,
                  fontStyle: FontStyle.italic,
                ),
              ),
            ],
            if (update.attachments.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                '${update.attachments.length} attachment(s)',
                style: const TextStyle(
                  color: Colors.blue,
                  fontSize: 12,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
