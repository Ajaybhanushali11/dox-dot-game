// lib/screens/carousel_screen.dart

import 'package:flutter/material.dart';

import '../widgets/header_section.dart';
import 'new_screen.dart';

class CarouselScreen extends StatefulWidget {
  final List<Map<String, String>> carouselItems;

  const CarouselScreen({Key? key, required this.carouselItems})
      : super(key: key);

  @override
  _CarouselScreenState createState() => _CarouselScreenState();
}

class _CarouselScreenState extends State<CarouselScreen> {
  final PageController _pageController = PageController(viewportFraction: 0.7);
  int _currentPage = 0;

  @override
  void initState() {
    super.initState();
    // Listen for changes to page
    _pageController.addListener(() {
      setState(() {});
    });
  }

  void _navigateToPage(int page) {
    if (page >= 0 && page < widget.carouselItems.length) {
      _pageController.animateToPage(
        page,
        duration: Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(children: [
        Column(
          children: [
            const HeaderSection(
              username: "Guest1653",
              level: "1",
              coins: 5100,
              diamonds: 100,
            ),
            Expanded(
              child: Stack(
                alignment: Alignment.center,
                children: [
                  PageView.builder(
                    controller: _pageController,
                    onPageChanged: (index) {
                      setState(() {
                        _currentPage = index;
                      });
                    },
                    itemCount: widget.carouselItems.length,
                    itemBuilder: (context, index) {
                      double scale = 1.0;

                      // Calculate page offset for smooth transition
                      if (_pageController.position.haveDimensions) {
                        double pageOffset =
                            (_pageController.page! - index).abs();
                        scale = (1 - (0.2 * pageOffset)).clamp(0.8, 1.0);
                      }

                      final item = widget.carouselItems[index];
                      return GestureDetector(
                        onTap: () {
                          // Navigate to a new page when tapped
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => NewScreen(
                                title: item['title']!,
                                prize: item['prize']!,
                              ),
                            ),
                          );
                        },
                        child: Center(
                          child: Transform.scale(
                            scale: scale,
                            child: SizedBox(
                              height: 450,
                              width: 300,
                              child: Container(
                                margin: EdgeInsets.symmetric(
                                    horizontal: 10, vertical: 10),
                                padding: EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: Color(int.parse(item['color']!)),
                                  borderRadius: BorderRadius.circular(16),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black26,
                                      blurRadius: 10,
                                      offset: Offset(0, 5),
                                    ),
                                  ],
                                ),
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Text(
                                      item['title']!,
                                      style: TextStyle(
                                        fontSize: 24,
                                        color: Colors.white,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    SizedBox(height: 10),
                                    Text(
                                      'Prize: ${item['prize']}',
                                      style: TextStyle(
                                          fontSize: 18, color: Colors.white),
                                    ),
                                    Text(
                                      'Players online: ${item['players']}',
                                      style: TextStyle(
                                          fontSize: 16, color: Colors.white70),
                                    ),
                                    Text(
                                      'Entry fee: ${item['entryFee']}',
                                      style: TextStyle(
                                          fontSize: 16, color: Colors.white70),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                  // Navigation buttons
                  Positioned(
                    left: 10,
                    child: GestureDetector(
                      onTap: () => _navigateToPage(_currentPage - 1),
                      child: CircleAvatar(
                        backgroundColor: Colors.black54,
                        radius: 20,
                        child: Icon(
                          Icons.arrow_back,
                          color: Colors.white,
                          size: 24,
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    right: 10,
                    child: GestureDetector(
                      onTap: () => _navigateToPage(_currentPage + 1),
                      child: CircleAvatar(
                        backgroundColor: Colors.black54,
                        radius: 20,
                        child: Icon(
                          Icons.arrow_forward,
                          color: Colors.white,
                          size: 24,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),

        // Custom navigation button in the bottom-left corner
        Positioned(
          bottom: 20, // Distance from the bottom edge
          left: 20, // Distance from the left edge
          child: GestureDetector(
            onTap: () {
              Navigator.pop(context); // Navigate back
            },
            child: Container(
              height: 50,
              width: 50,
              padding: EdgeInsets.only(left: 10, right: 10),
              decoration: BoxDecoration(
                color: Colors.blue, // Button color
                borderRadius: BorderRadius.circular(10), // Rounded corners
                boxShadow: [
                  BoxShadow(
                    color: Colors.black26,
                    blurRadius: 5,
                    offset: Offset(2, 2),
                  ),
                ],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.arrow_back, // Back icon
                    color: Colors.white,
                    size: 30,
                  ),
                ],
              ),
            ),
          ),
        ),
      ]),
    );
  }
}
