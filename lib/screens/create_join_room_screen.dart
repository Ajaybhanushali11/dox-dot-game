import 'package:flutter/material.dart';

class CreateJoinRoomScreen extends StatefulWidget {
  final ValueChanged<void> onCreate;
  final ValueChanged<String> onJoin;

  const CreateJoinRoomScreen({
    Key? key,
    required this.onCreate,
    required this.onJoin,
  }) : super(key: key);

  @override
  _CreateJoinRoomScreenState createState() => _CreateJoinRoomScreenState();
}

class _CreateJoinRoomScreenState extends State<CreateJoinRoomScreen> {
  bool isCreate = true;
  int entryFee = 100;
  final joinCodeCtrl = TextEditingController();

  @override
  void dispose() {
    joinCodeCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext ctx) {
    return Scaffold(
      backgroundColor: Colors.blue[800],
      body: Center(
        child: Container(
          width: 300,
          padding: EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.blue[600],
            borderRadius: BorderRadius.circular(12),
            boxShadow: [
              BoxShadow(color: Colors.black45, blurRadius: 8, spreadRadius: 2),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // tabs
              Row(
                children: [
                  _tabButton("Create", isCreate),
                  _tabButton("Join", !isCreate),
                ],
              ),
              SizedBox(height: 16),

              // content
              if (isCreate) _buildCreateContent() else _buildJoinContent(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _tabButton(String text, bool selected) {
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => isCreate = (text == "Create")),
        child: Container(
          alignment: Alignment.center,
          padding: EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: selected ? Colors.yellow[700] : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            text,
            style: TextStyle(
              fontSize: 18,
              color: selected ? Colors.red[900] : Colors.white,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCreateContent() {
    return Column(
      children: [
        Text("SELECT LOBBY", style: _headerStyle()),
        SizedBox(height: 16),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            IconButton(
              icon: Icon(Icons.remove_circle_outline,
                  color: Colors.white, size: 32),
              onPressed: () {
                if (entryFee > 50) setState(() => entryFee -= 50);
              },
            ),
            SizedBox(width: 12),
            Container(
              padding: EdgeInsets.symmetric(vertical: 12, horizontal: 24),
              decoration: BoxDecoration(
                color: Colors.white12,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text("₹$entryFee",
                  style: TextStyle(fontSize: 24, color: Colors.white)),
            ),
            SizedBox(width: 12),
            IconButton(
              icon:
                  Icon(Icons.add_circle_outline, color: Colors.white, size: 32),
              onPressed: () {
                setState(() => entryFee += 50);
              },
            ),
          ],
        ),
        SizedBox(height: 24),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.green[800],
            padding: EdgeInsets.symmetric(vertical: 12, horizontal: 32),
          ),
          onPressed: () => widget.onCreate(null),
          child: Text("Create Room", style: TextStyle(fontSize: 20)),
        )
      ],
    );
  }

  Widget _buildJoinContent() {
    return Column(
      children: [
        Text("Enter Private Code", style: _headerStyle()),
        SizedBox(height: 16),
        TextField(
          controller: joinCodeCtrl,
          textAlign: TextAlign.center,
          style: TextStyle(color: Colors.white, fontSize: 20),
          decoration: InputDecoration(
            hintText: "Enter private code here…",
            hintStyle: TextStyle(color: Colors.white54),
            filled: true,
            fillColor: Colors.white12,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide.none,
            ),
          ),
        ),
        SizedBox(height: 24),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.green[800],
            padding: EdgeInsets.symmetric(vertical: 12, horizontal: 32),
          ),
          onPressed: () => widget.onJoin(joinCodeCtrl.text.trim()),
          child: Text("Join Room", style: TextStyle(fontSize: 20)),
        )
      ],
    );
  }

  TextStyle _headerStyle() => TextStyle(
        fontSize: 22,
        color: Colors.yellowAccent,
        fontWeight: FontWeight.bold,
      );
}
