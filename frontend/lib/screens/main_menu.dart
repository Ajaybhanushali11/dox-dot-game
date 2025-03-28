import 'package:flutter/material.dart';
import 'package:gap/gap.dart';

import '../component/gradient_background.dart';
import '../data/menu_navigation.dart';
import '../models/menu_item.dart';
import '../service/auth/auth_service.dart';
import '../service/auth/auth_toggle_screen.dart';
import '../widgets/header_section.dart';
import '../widgets/menu_card.dart';

class MainMenu extends StatelessWidget {
  final AuthService authService = AuthService(); // Create an instance

  MainMenu({super.key});

  void handleLogout(BuildContext context) async {
    await authService.logout(); // Token ko remove karenge
    // Navigator ko use karke AuthToggleScreen pe redirect karenge
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (context) => AuthToggleScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Get screen size
    double maxWidth = MediaQuery.of(context).size.width;
    double maxHeight = MediaQuery.of(context).size.height;

    return SafeArea(
        child: Scaffold(
      // backgroundColor: Colors.blue[100],
      body: GradientBackground(
          centerColors: [
            Colors.white,
            //const Color.fromRGBO(100, 181, 246, 1)
          ], // Center Color
          cornerColors: [
            //Colors.blue.shade500,
            // Colors.blue.shade600,
            Colors.blue.shade600,
            Colors.blue.shade800,
          ],
          child: Center(
            child: Container(
              width: maxWidth, // Max width defined
              height: maxHeight, // Max height defined
              padding: EdgeInsets.all(5),
              child: Column(
                children: [
                  ElevatedButton(
                    onPressed: () => handleLogout(context),
                    child: const Text('Logout'),
                  ),

                  // Header Section
                  const HeaderSection(
                    username: "Guest1653",
                    level: "1",
                    coins: 5100,
                    diamonds: 100,
                  ),

                  Gap(50),
                  Text(' here are logo and text'),
                  // Add Logologo Section
                  /*Image.asset(
            'assets/logo.png', // Replace with your actual logo path
            height: screenHeight * 0.2,
            width: screenWidth * 0.4,
          ),*/
                  Gap(120),
                  Container(
                      width: 340, //320
                      height: 340,
                      // color: Colors.blue,

                      padding: const EdgeInsets.fromLTRB(4, 8, 4, 8),
                      child: menuData.isEmpty
                          ? const Center(child: Text("No menu items available"))
                          : Container(
                              width: 340,
                              height: 340,
                              padding: const EdgeInsets.fromLTRB(4, 8, 4, 8),
                              child: menuData.isEmpty
                                  ? const Center(
                                      child: Text("No menu items available"))
                                  : Column(
                                      mainAxisSize: MainAxisSize
                                          .min, // Jo space chahiye utna hi lega
                                      children: menuData.map((item) {
                                        return Padding(
                                          padding: const EdgeInsets.symmetric(
                                              vertical: 8.0),
                                          child: SizedBox(
                                            height:
                                                120, // Fixed height har item ki
                                            child: MenuCard(
                                              icon: item.icon,
                                              title: item.title,
                                              subtitle: item.subtitle,
                                              backgroundColor: item.color,
                                              onTap: () {
                                                MenuNavigationHandler(context)
                                                    .navigate(item.title);
                                              },
                                            ),
                                          ),
                                        );
                                      }).toList(),
                                    ),
                            )
                      /*ListView.builder(
                            // itemExtent: 100, // Fixed item height
                            itemCount: menuData.length,
                            shrinkWrap: true, // is se scroll nhi hoga
                            physics: NeverScrollableScrollPhysics(),
                            itemBuilder: (context, index) {
                              final item = menuData[index];
                              return Padding(
                                padding:
                                    const EdgeInsets.symmetric(vertical: 8.0),
                                child: SizedBox(
                                  height: MediaQuery.of(context).size.height *
                                      0.15, //(data: data, child: child), // Explicit height
                                  child: MenuCard(
                                    icon: item.icon,
                                    title: item.title,
                                    subtitle: item.subtitle,
                                    backgroundColor: item.color,
                                    onTap: () {
                                      MenuNavigationHandler(context)
                                          .navigate(item.title);
                                    },
                                  ),
                                ),
                              );
                            },
                          ),*/

                      ///
                      //// ye 4 model me us krna
                      /* GridView.count(
                        crossAxisCount: 2, // 2 columns
                        crossAxisSpacing: 16,
                        mainAxisSpacing: 16,
                        shrinkWrap: true,
                        physics: NeverScrollableScrollPhysics(),
      
                        children: List.generate(menuData.length, (index) {
                          return MenuCard(
                              icon: menuData[index].icon,
                              title: menuData[index].title,
                              subtitle: menuData[index].subtitle,
                              backgroundColor: menuData[index].color,
                              onTap: () {
                                // is ka hamne function bnaya he jise call kr sakte he
                                // Instantiate the MenuNavigationHandler and call navigate
                                MenuNavigationHandler(context)
                                    .navigate(menuData[index].title);
                              } // You can adjust the color if needed
                              );
                        }),
                      ),*/
                      ),
                  Gap(10), // is ka use  ham  dusrigame ke liye kr sakte he
                  /* Center(
            child: Container(
              color: Colors.black,
              width: 300,
              height: 100,
              padding: EdgeInsets.symmetric(horizontal: 20),
              child: GridView.count(
                crossAxisCount: 3, // 3 buttons per row
                crossAxisSpacing: 16,
                mainAxisSpacing: 16,
                shrinkWrap: true,
                physics: NeverScrollableScrollPhysics(),
                children: List.generate(
                  3, // Adjust this based on your button count
                  (index) => GestureDetector(
                    onTap: () {
                      // Define button action
                      print("Button ${index + 1} clicked");
                    },
                    child: Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(30),
                        shape: BoxShape
                            .rectangle, // Circular shape for the button
                        color: Colors.blue, // Button background
                        border: Border.all(color: Colors.yellow, width: 3),
                      ),
                      child: Center(
                        child: Icon(
                          _getIconForIndex(index), // Icon for the button
                          size: 40,
                          color: Colors.yellow, // Icon color
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),*/
                  Text('hello welcom Home'),
                  // bottom navigation bar
                ],
              ),
            ),
          )),
    ));
  }
}
