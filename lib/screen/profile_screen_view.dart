import 'dart:convert';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import '../widgets/circular_avatar.dart';

class ProfileScreenView extends StatefulWidget {
  final String userId;

  const ProfileScreenView({super.key, required this.userId});

  @override
  State<ProfileScreenView> createState() => _ProfileScreenViewState();
}

class _ProfileScreenViewState extends State<ProfileScreenView>
    with TickerProviderStateMixin {
  late AnimationController _mainController;
  late AnimationController _pulseController;
  late AnimationController _parallaxController;
  late ScrollController _scrollController;

  late Animation<double> _fadeAnimation;
  late Animation<double> _scaleAnimation;
  late Animation<double> _pulseAnimation;
  late Animation<double> _parallaxAnimation;

  bool _isLoading = true;
  bool _isBioExpanded = false;
  Map<String, dynamic>? _userData;
  String? _profileImageUrl;

  @override
  void initState() {
    super.initState();
    _initializeAnimations();
    _startLoadingAnimation();
    _fetchUserData();
  }

  void _initializeAnimations() {
    _mainController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );

    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat(reverse: true);

    _parallaxController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 5000),
    )..repeat(reverse: true);

    _scrollController = ScrollController();

    _fadeAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(
      CurvedAnimation(
        parent: _mainController,
        curve: const Interval(0.0, 0.6, curve: Curves.easeOut),
      ),
    );

    _scaleAnimation = Tween<double>(
      begin: 0.95,
      end: 1.0,
    ).animate(
      CurvedAnimation(
        parent: _mainController,
        curve: const Interval(0.0, 0.6, curve: Curves.easeOut),
      ),
    );

    _pulseAnimation = Tween<double>(
      begin: 1.0,
      end: 1.05,
    ).animate(_pulseController);

    _parallaxAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(_parallaxController);
  }

  void _startLoadingAnimation() {
    Future.delayed(const Duration(milliseconds: 500), () {
      if (mounted) {
        _mainController.forward();
      }
    });
  }

  Future<void> _fetchUserData() async {
    try {
      final url = Uri.parse(
        'https://sportsapp1-31d70-default-rtdb.firebaseio.com/users/${widget.userId}.json',
      );
      final response = await http.get(url);

      if (response.statusCode == 200 && response.body != 'null') {
        final data = json.decode(response.body);
        setState(() {
          _userData = data;
          _profileImageUrl = data['imageUrl'];
          _isLoading = false;
        });
      } else {
        setState(() {
          _isLoading = false;
        });
      }
    } catch (e) {
      print('Error fetching user data: $e');
      setState(() {
        _isLoading = false;
      });
    }
  }

  @override
  void dispose() {
    _mainController.dispose();
    _pulseController.dispose();
    _parallaxController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final screenSize = MediaQuery.of(context).size;

    return Scaffold(
      backgroundColor: Colors.transparent,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: const Text(
          'Profile',
          style: TextStyle(color: Colors.white),
        ),
      ),
      body: Stack(
        children: [
          // Animated Background
          AnimatedBuilder(
            animation: _parallaxAnimation,
            builder: (context, child) {
              return CustomPaint(
                painter: ModernBackgroundPainter(_parallaxAnimation.value),
                size: Size.infinite,
              );
            },
          ),

          // Main Content
          SafeArea(
            child:
                _isLoading
                    ? _buildSkeletonScreen()
                    : _buildMainContent(context, screenSize),
          ),
        ],
      ),
    );
  }

  Widget _buildSkeletonScreen() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const CircularProgressIndicator(),
          const SizedBox(height: 20),
          Text(
            'Loading profile...',
            style: TextStyle(color: Colors.white.withOpacity(0.7)),
          ),
        ],
      ),
    );
  }

  Widget _buildSkeletonText({double width = 0.8}) {
    return Container(
      width: MediaQuery.of(context).size.width * width,
      height: 20,
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.2),
        borderRadius: BorderRadius.circular(10),
      ),
    );
  }

  Widget _buildMainContent(BuildContext context, Size screenSize) {
    if (_userData == null) {
      return Center(
        child: Text(
          'User not found',
          style: TextStyle(color: Colors.white.withOpacity(0.7)),
        ),
      );
    }

    return AnimatedBuilder(
      animation: _mainController,
      builder: (context, child) {
        return FadeTransition(
          opacity: _fadeAnimation,
          child: ScaleTransition(
            scale: _scaleAnimation,
            child: CustomScrollView(
              controller: _scrollController,
              physics: const BouncingScrollPhysics(),
              slivers: [
                // Header Section with Image
                _buildHeaderSection(screenSize),

                // Profile Content
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Column(
                      children: [
                        const SizedBox(height: 20),

                        // Basic Info Section
                        _buildBasicInfoSection(),
                        const SizedBox(height: 24),

                        // Bio Section
                        _buildBioSection(),
                        const SizedBox(height: 24),

                        // Personal Details Section
                        _buildPersonalDetailsSection(),
                        const SizedBox(height: 24),

                        // Hobbies & Interests Section
                        _buildHobbiesSection(),
                        const SizedBox(height: 24),

                        // Lifestyle Section
                        _buildLifestyleSection(),
                        const SizedBox(height: 40),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildHeaderSection(Size screenSize) {
    return SliverAppBar(
      expandedHeight: screenSize.height * 0.4,
      floating: false,
      pinned: true,
      backgroundColor: Colors.transparent,
      elevation: 0,
      flexibleSpace: FlexibleSpaceBar(
        background: Container(
          child: Stack(
            children: [
              // Profile Image
              Positioned.fill(child: _buildProfileImage()),

              // Gradient Overlay
              Positioned.fill(
                child: Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.transparent,
                        Colors.black.withOpacity(0.7),
                      ],
                    ),
                  ),
                ),
              ),

              // User Name
              Positioned(
                bottom: 20,
                left: 20,
                right: 20,
                child: Text(
                  _userData?['name'] ?? 'Unknown',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                    shadows: [
                      Shadow(
                        blurRadius: 10.0,
                        color: Colors.black,
                        offset: Offset(2.0, 2.0),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildProfileImage() {
    if (_profileImageUrl == null || _profileImageUrl!.isEmpty) {
      return _buildDefaultAvatar();
    }

    return Container(
      width: double.infinity,
      height: double.infinity,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            const Color(0xFF8B5CF6),
            const Color(0xFF3B82F6),
            const Color(0xFF1E40AF),
          ],
        ),
      ),
      child: _buildUserImage(_profileImageUrl!),
    );
  }

  Widget _buildDefaultAvatar() {
    return Container(
      width: double.infinity,
      height: double.infinity,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            const Color(0xFF8B5CF6),
            const Color(0xFF3B82F6),
            const Color(0xFF1E40AF),
          ],
        ),
      ),
      child: Center(
        child: Icon(
          Icons.person,
          size: 80,
          color: Colors.white.withOpacity(0.7),
        ),
      ),
    );
  }

  Widget _buildUserImage(String imageUrl) {
    return Image.network(
      imageUrl,
      fit: BoxFit.cover,
      errorBuilder: (context, error, stackTrace) {
        return _buildDefaultAvatar();
      },
      loadingBuilder: (context, child, loadingProgress) {
        if (loadingProgress == null) return child;
        return Center(
          child: CircularProgressIndicator(
            value: loadingProgress.expectedTotalBytes != null
                ? loadingProgress.cumulativeBytesLoaded /
                    loadingProgress.expectedTotalBytes!
                : null,
            color: Colors.white,
          ),
        );
      },
    );
  }

  Widget _buildBasicInfoSection() {
    return _buildGlassCard(
      child: Row(
        children: [
          CircularAvatar(
            imageUrl: _profileImageUrl,
            userId: widget.userId,
            radius: 30,
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _userData?['name'] ?? 'Unknown',
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  _userData?['email'] ?? 'No email provided',
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.7),
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Icon(
                      Icons.verified,
                      size: 16,
                      color: Colors.blue.shade300,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      'Verified User',
                      style: TextStyle(
                        color: Colors.blue.shade300,
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBioSection() {
    final bioText = _userData?['bio'] ?? 'No bio available';
    final isLongBio = bioText.length > 100;

    return _buildGlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.info_outline, color: Colors.white, size: 20),
              const SizedBox(width: 8),
              const Text(
                'About Me',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          AnimatedCrossFade(
            duration: const Duration(milliseconds: 300),
            crossFadeState:
                _isBioExpanded
                    ? CrossFadeState.showSecond
                    : CrossFadeState.showFirst,
            firstChild: Text(
              isLongBio ? '${bioText.substring(0, 100)}...' : bioText,
              style: TextStyle(
                color: Colors.white.withOpacity(0.9),
                height: 1.5,
              ),
            ),
            secondChild: Text(
              bioText,
              style: TextStyle(
                color: Colors.white.withOpacity(0.9),
                height: 1.5,
              ),
            ),
          ),
          if (isLongBio) ...[  
            const SizedBox(height: 8),
            GestureDetector(
              onTap: () {
                setState(() {
                  _isBioExpanded = !_isBioExpanded;
                });
              },
              child: Text(
                _isBioExpanded ? 'Show Less' : 'Show More',
                style: const TextStyle(
                  color: Colors.blue,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildPersonalDetailsSection() {
    return _buildGlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Personal Details',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 16),
          _buildDetailItem(Icons.person, 'Name', _userData?['name'] ?? 'N/A'),
          _buildDetailItem(Icons.email, 'Email', _userData?['email'] ?? 'N/A'),
          _buildDetailItem(Icons.cake, 'Age', _userData?['age']?.toString() ?? 'N/A'),
          if (_userData?['phoneNumber'] != null && _userData!['phoneNumber'].isNotEmpty)
            _buildDetailItem(Icons.phone, 'Phone', _userData!['phoneNumber']),
          if (_userData?['gender'] != null && _userData!['gender'].isNotEmpty)
            _buildDetailItem(Icons.person_outline, 'Gender', _userData!['gender']),
          if (_userData?['location'] != null && _userData!['location'].isNotEmpty)
            _buildDetailItem(Icons.location_on, 'Location', _userData!['location']),
          _buildDetailItem(
            Icons.verified,
            'Status',
            'Verified',
            isVerified: true,
          ),
        ],
      ),
    );
  }

  Widget _buildDetailItem(IconData icon, String label, String value, {bool isVerified = false}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Icon(
            icon,
            size: 18,
            color: isVerified ? Colors.blue.shade300 : Colors.white.withOpacity(0.7),
          ),
          const SizedBox(width: 8),
          SizedBox(
            width: 80,
            child: Text(
              '$label:',
              style: TextStyle(
                color: Colors.white.withOpacity(0.7),
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                color: isVerified ? Colors.blue.shade300 : Colors.white,
                fontWeight: isVerified ? FontWeight.w600 : FontWeight.normal,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHobbiesSection() {
    final hobbies = _userData?['hobbies'] as List<dynamic>? ?? [
      'Fitness',
      'Travel',
      'Photography',
      'Cooking',
      'Reading',
      'Music',
    ];

    return _buildGlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Hobbies & Interests',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: hobbies.map((hobby) => _buildHobbyChip(hobby)).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildHobbyChip(String hobby) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: Colors.white.withOpacity(0.2),
          width: 1,
        ),
      ),
      child: Text(
        hobby,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 12,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }

  Widget _buildLifestyleSection() {
    final lifestyleItems = _userData?['lifestyle'] as List<dynamic>? ?? [
      'Active',
      'Traveler',
      'Foodie'
    ];

    return _buildGlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Lifestyle',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: lifestyleItems
                .map((item) => _buildLifestyleItem(_getLifestyleIcon(item), item))
                .toList(),
          ),
        ],
      ),
    );
  }

  IconData _getLifestyleIcon(String lifestyle) {
    switch (lifestyle.toLowerCase()) {
      case 'active':
        return Icons.directions_run;
      case 'traveler':
        return Icons.flight;
      case 'foodie':
        return Icons.restaurant;
      case 'creative':
        return Icons.palette;
      case 'social':
        return Icons.people;
      case 'tech':
        return Icons.computer;
      default:
        return Icons.star;
    }
  }

  Widget _buildLifestyleItem(IconData icon, String label) {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.1),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: Colors.white, size: 24),
        ),
        const SizedBox(height: 8),
        Text(
          label,
          style: const TextStyle(color: Colors.white, fontSize: 12),
        ),
      ],
    );
  }

  Widget _buildGlassCard({required Widget child}) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: Colors.white.withOpacity(0.2),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 10,
            spreadRadius: 0,
          ),
        ],
      ),
      child: child,
    );
  }
}

class ModernBackgroundPainter extends CustomPainter {
  final double animationValue;

  ModernBackgroundPainter(this.animationValue);

  @override
  void paint(Canvas canvas, Size size) {
    final width = size.width;
    final height = size.height;

    // Create gradient background
    final Paint backgroundPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          const Color(0xFF1E293B),
          const Color(0xFF0F172A),
        ],
      ).createShader(Rect.fromLTWH(0, 0, width, height));

    canvas.drawRect(Rect.fromLTWH(0, 0, width, height), backgroundPaint);

    // Draw animated shapes
    final shapePaint1 = Paint()
      ..color = const Color(0xFF3B82F6).withOpacity(0.1)
      ..style = PaintingStyle.fill;

    final shapePaint2 = Paint()
      ..color = const Color(0xFF8B5CF6).withOpacity(0.1)
      ..style = PaintingStyle.fill;

    // Animated circle 1
    final circle1Center = Offset(
      width * 0.2 + width * 0.1 * sin(animationValue * 2 * 3.14),
      height * 0.3 + height * 0.05 * cos(animationValue * 2 * 3.14),
    );
    canvas.drawCircle(circle1Center, width * 0.3, shapePaint1);

    // Animated circle 2
    final circle2Center = Offset(
      width * 0.7 + width * 0.05 * cos(animationValue * 2 * 3.14),
      height * 0.6 + height * 0.1 * sin(animationValue * 2 * 3.14),
    );
    canvas.drawCircle(circle2Center, width * 0.25, shapePaint2);
  }

  @override
  bool shouldRepaint(ModernBackgroundPainter oldDelegate) {
    return oldDelegate.animationValue != animationValue;
  }
}