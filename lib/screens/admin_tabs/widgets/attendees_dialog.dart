import 'package:flutter/material.dart';
import 'package:tua_pilates_mobil/models/attendee_model.dart';

class AttendeesDialog extends StatelessWidget {
  final String classTitle;
  final List<Attendee> attendees;
  final bool isLoading;
  final bool isAdmin;
  final Function(Attendee attendee)? onCancelBooking;

  const AttendeesDialog({
    super.key,
    required this.classTitle,
    required this.attendees,
    this.isLoading = false,
    this.isAdmin = false,
    this.onCancelBooking,
  });

  void _showConfirmationDialog(BuildContext context, Attendee attendee) {
    if (onCancelBooking == null) return;
    showDialog(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          title: const Text('Rezervasyonu İptal Et'),
          content: Text(
              '${attendee.fullName} adlı üyenin rezervasyonunu iptal etmek istediğinize emin misiniz? Ders hakkı iade edilecektir.'),
          actions: <Widget>[
            TextButton(
              child: const Text('Vazgeç'),
              onPressed: () => Navigator.of(dialogContext).pop(),
            ),
            TextButton(
              child: const Text('Evet, İptal Et',
                  style: TextStyle(color: Colors.red)),
              onPressed: () {
                Navigator.of(dialogContext).pop();
                onCancelBooking!(attendee);
              },
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('"$classTitle" Katılımcıları'),
      content: SizedBox(
        width: double.maxFinite,
        child: isLoading
            ? const Center(child: CircularProgressIndicator())
            : attendees.isEmpty
                ? const Center(
                    child: Text('Bu derse kayıtlı katılımcı bulunmamaktadır.'))
                : ListView.builder(
                    shrinkWrap: true,
                    itemCount: attendees.length,
                    itemBuilder: (context, index) {
                      final attendee = attendees[index];
                      return ListTile(
                        title: Text(attendee.fullName),
                        subtitle: Text(attendee.phoneNumber ?? 'Telefon yok'),
                        trailing: isAdmin
                            ? TextButton(
                                onPressed: () =>
                                    _showConfirmationDialog(context, attendee),
                                style: TextButton.styleFrom(
                                  foregroundColor: Colors.red,
                                  backgroundColor: Colors.red.withOpacity(0.1),
                                ),
                                child: const Text('İptal Et'),
                              )
                            : null,
                      );
                    },
                  ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Kapat'),
        ),
      ],
    );
  }
}
