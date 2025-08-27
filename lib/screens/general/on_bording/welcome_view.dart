import 'package:fitfusion/screens/general/user_login_screen.dart';
import 'package:flutter/material.dart';
import 'package:fitfusion/common/color_extension.dart';
import 'package:fitfusion/common_widget/round_button.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class WelcomView extends StatefulWidget {
  const WelcomView({super.key});

  @override
  State<WelcomView> createState() => _WelcomViewState();
}

class _WelcomViewState extends State<WelcomView> {
  late String name = ""; // Variable to store username

  @override
  void initState() {
    super.initState();
    getUserData(); // Make request to Firestore to get username
  }

  // Get username from Firestore
  void getUserData() async {
    try {
      String uid = FirebaseAuth.instance.currentUser!.uid;
      DocumentSnapshot userSnapshot =
          await FirebaseFirestore.instance
              .collection(
                'users',
              ) // Collection name where user information is stored
              .doc(uid)
              .get();

      setState(() {
        name = userSnapshot['name']; // Get username from Firestore
      });
    } catch (e) {
      // ignore: avoid_print
      print("Error: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    var media = MediaQuery.of(context).size;
    return Scaffold(
      backgroundColor: TColor.white,
      body: SafeArea(
        child: Container(
          width: media.width,
          padding: const EdgeInsets.symmetric(vertical: 15, horizontal: 25),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            mainAxisSize: MainAxisSize.max,
            children: [
              Image.asset(
                "lib/assets/img/welcome.png",
                height: media.width * 1.20,
                width: media.width * 0.75,
                fit: BoxFit.fitWidth,
              ),
              SizedBox(
                // add row spacing
                height: media.width * 0.01,
              ),
              Text(
                "Welcome $name", // Add username
                style: TextStyle(
                  color: TColor.black,
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                "Everything is Ready, You're Set to Get Moving Now",
                style: TextStyle(color: TColor.gray, fontSize: 14),
              ),
              SizedBox(height: media.width * 0.05),
              const Spacer(),
              RoundButton(
                title: "Main Menu",
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => UserLoginScreen()),
                  );
                },
                elevation: 0,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
