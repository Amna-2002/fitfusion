import 'package:flutter/material.dart';

class CustomHeader extends StatelessWidget {
  final bool makeItemsWhite;
  final int pageIndex;
  final bool useWhiteLogo;
  const CustomHeader({
    super.key,
    this.makeItemsWhite = false,
    required this.pageIndex,
    this.useWhiteLogo = false,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          IconButton(
            onPressed: () {
              Navigator.pop(context);
            },
            icon: Icon(
              Icons.arrow_back_ios,
              color: makeItemsWhite ? Colors.white : Colors.black,
            ),
          ),
          Image.asset(
            useWhiteLogo
                ? "lib/assets/logos/logo_white.png"
                : "lib/assets/logos/logo.png",
            width: MediaQuery.sizeOf(context).width * 0.4,
          ),
          Text(
            '$pageIndex to 5',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w500,
              color: makeItemsWhite ? Colors.white : Colors.black87,
            ),
          ),
        ],
      ),
    );
  }
}
