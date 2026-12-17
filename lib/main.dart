import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:turnable_page/turnable_page.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.white,
      statusBarIconBrightness: Brightness.dark,
      systemNavigationBarColor: Colors.white,
      systemNavigationBarIconBrightness: Brightness.dark,
    ),
  );
  runApp(const KhatmahApp());
}

class KhatmahApp extends StatelessWidget {
  const KhatmahApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'الختمة',
      theme: ThemeData(
        scaffoldBackgroundColor: Colors.white,
        useMaterial3: true,
      ),
      home: const MushafMainScreen(),
    );
  }
}

class MushafMainScreen extends StatefulWidget {
  const MushafMainScreen({super.key});

  @override
  State<MushafMainScreen> createState() => _MushafMainScreenState();
}

class _MushafMainScreenState extends State<MushafMainScreen> {
  static const int totalPages = 20; // مؤقت للتجربة (1..20) ثم نعيده إلى 604

  int _currentPage = 1; // 1..20 حالياً
  bool _isVerticalMode = false; // false = أفقي (turnable_page)، true = عمودي
  bool _isFullImmersive = false; // وضع العين (إخفاء شريط الإشعارات)

  late TurnablePageController _turnableController;
  late ScrollController _verticalController;
  double _innerContentHeight = 0;

  @override
  void initState() {
    super.initState();
    _turnableController = TurnablePageController();
    _verticalController = ScrollController()..addListener(_onVerticalScroll);
    _loadSavedState();
  }

  Future<void> _loadSavedState() async {
    final prefs = await SharedPreferences.getInstance();
    final savedPage = prefs.getInt('last_page') ?? 1;
    final savedMode = prefs.getBool('is_vertical') ?? false;

    setState(() {
      _currentPage = savedPage.clamp(1, totalPages);
      _isVerticalMode = savedMode;
    });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_isVerticalMode && _innerContentHeight > 0 && _verticalController.hasClients) {
        _verticalController.jumpTo((_currentPage - 1) * _innerContentHeight);
      } else if (!_isVerticalMode && _turnableController.hasClients) {
        _turnableController.jumpToPage(_currentPage - 1);
      }
    });
  }

  Future<void> _savePage(int page) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('last_page', page);
  }

  Future<void> _toggleReadingMode() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _isVerticalMode = !_isVerticalMode;
    });
    await prefs.setBool('is_vertical', _isVerticalMode);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_isVerticalMode && _innerContentHeight > 0 && _verticalController.hasClients) {
        _verticalController.jumpTo((_currentPage - 1) * _innerContentHeight);
      } else if (!_isVerticalMode && _turnableController.hasClients) {
        _turnableController.jumpToPage(_currentPage - 1);
      }
    });

    if (mounted) {
      ScaffoldMessenger.of(context).clearSnackBars();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _isVerticalMode ? 'وضع القراءة: عمودي' : 'وضع القراءة: أفقي',
            textAlign: TextAlign.center,
          ),
          duration: const Duration(milliseconds: 900),
          behavior: SnackBarBehavior.floating,
          width: 180,
        ),
      );
    }
  }

  void _toggleImmersiveMode() {
    setState(() {
      _isFullImmersive = !_isFullImmersive;
    });
    if (_isFullImmersive) {
      SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    } else {
      SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    }
  }

  void _onVerticalScroll() {
    if (!_isVerticalMode || _innerContentHeight <= 0 || !_verticalController.hasClients) return;
    final calculatedPage = (_verticalController.offset / _innerContentHeight).round() + 1;
    final clampedPage = calculatedPage.clamp(1, totalPages);
    if (clampedPage != _currentPage) {
      setState(() {
        _currentPage = clampedPage;
      });
      _savePage(clampedPage);
    }
  }

  void _jumpToPage(int targetPage) {
    final page = targetPage.clamp(1, totalPages);
    setState(() {
      _currentPage = page;
    });
    _savePage(page);

    if (_isVerticalMode && _innerContentHeight > 0 && _verticalController.hasClients) {
      _verticalController.jumpTo((page - 1) * _innerContentHeight);
    } else if (!_isVerticalMode && _turnableController.hasClients) {
      _turnableController.jumpToPage(page - 1);
    }
  }

  void _showQuickPageDialog() {
    final controller = TextEditingController(text: _currentPage.toString());
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('الانتقال إلى صفحة', textAlign: TextAlign.right),
        content: TextField(
          controller: controller,
          keyboardType: TextInputType.number,
          textAlign: TextAlign.center,
          decoration: const InputDecoration(
            hintText: 'أدخل رقم الصفحة (1 - $totalPages)',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('إلغاء'),
          ),
          ElevatedButton(
            onPressed: () {
              final page = int.tryParse(controller.text);
              if (page != null && page >= 1 && page <= totalPages) {
                _jumpToPage(page);
              }
              Navigator.pop(ctx);
            },
            child: const Text('انتقال'),
          ),
        ],
      ),
    );
  }

  int _getJuzNumber(int page) {
    if (page <= 21) return 1;
    return ((page - 2) ~/ 20) + 1;
  }

  @override
  void dispose() {
    _turnableController.dispose();
    _verticalController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        top: !_isFullImmersive,
        bottom: !_isFullImmersive,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            final height = constraints.maxHeight;

            // هوامش المساحة الداخلية للإطار المفرّغ (نسبية لملء الشاشة في كلا الوضعين)
            final topInset = height * 0.052;
            final bottomInset = height * 0.058;
            final sideInset = width * 0.054;

            final innerWidth = width - (sideInset * 2);
            _innerContentHeight = height - topInset - bottomInset;

            return Stack(
              fit: StackFit.expand,
              children: [
                // 1. طبقة صفحات المصحف داخل حدود الإطار بملء الشاشة في كلا الوضعين
                Padding(
                  padding: EdgeInsets.only(
                    top: topInset,
                    bottom: bottomInset,
                    left: sideInset,
                    right: sideInset,
                  ),
                  child: _isVerticalMode
                      ? ListView.builder(
                          controller: _verticalController,
                          padding: EdgeInsets.zero,
                          itemCount: totalPages,
                          itemExtent: _innerContentHeight,
                          itemBuilder: (context, index) {
                            return SizedBox(
                              width: innerWidth,
                              height: _innerContentHeight,
                              child: _buildPageImage(index + 1),
                            );
                          },
                        )
                      : Directionality(
                          textDirection: TextDirection.rtl,
                          child: TurnablePage.builder(
                            controller: _turnableController,
                            itemCount: totalPages,
                            onPageChanged: (index) {
                              setState(() {
                                _currentPage = index + 1;
                              });
                              _savePage(index + 1);
                            },
                            itemBuilder: (context, index, animation) {
                              return SizedBox(
                                width: innerWidth,
                                height: _innerContentHeight,
                                child: _buildPageImage(index + 1),
                              );
                            },
                          ),
                        ),
                ),

                // 2. طبقة الإطار المفرّغ يحيط بالصفحة من كل الجهات
                IgnorePointer(
                  child: Image.asset(
                    'assets/images/frame.png',
                    fit: BoxFit.fill,
                    width: width,
                    height: height,
                  ),
                ),

                // 3. النصوص داخل المستطيلين العلويين (رقم الصفحة والجزء)
                Positioned(
                  top: height * 0.012,
                  left: width * 0.18,
                  right: width * 0.18,
                  height: height * 0.032,
                  child: Row(
                    children: [
                      Expanded(
                        child: Center(
                          child: Text(
                            'صفحة $_currentPage',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF4A4A4A),
                            ),
                          ),
                        ),
                      ),
                      SizedBox(width: width * 0.14),
                      Expanded(
                        child: Center(
                          child: Text(
                            'الجزء ${_getJuzNumber(_currentPage)}',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF4A4A4A),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                // 4. الأزرار الشفافة فوق أيقونات الإطار
                // زر البحث (أعلى اليسار)
                Positioned(
                  top: height * 0.005,
                  left: width * 0.06,
                  width: width * 0.11,
                  height: height * 0.045,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: _showQuickPageDialog,
                  ),
                ),

                // زر القائمة (أعلى اليمين)
                Positioned(
                  top: height * 0.005,
                  right: width * 0.06,
                  width: width * 0.11,
                  height: height * 0.045,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: _showQuickPageDialog,
                  ),
                ),

                // زر العين (أسفل الإطار - يسار المنتصف)
                Positioned(
                  bottom: height * 0.005,
                  left: width * 0.34,
                  width: width * 0.10,
                  height: height * 0.048,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: _toggleImmersiveMode,
                  ),
                ),

                // زر المصحف (أسفل الإطار - منتصف: تبديل الوضع العمودي والأفقي)
                Positioned(
                  bottom: height * 0.005,
                  left: width * 0.44,
                  width: width * 0.12,
                  height: height * 0.052,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: _toggleReadingMode,
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildPageImage(int pageNumber) {
    return Image.asset(
      'assets/pages/$pageNumber.png',
      fit: BoxFit.fill,
      gaplessPlayback: true,
      errorBuilder: (context, error, stackTrace) {
        return Center(
          child: Text(
            'صفحة $pageNumber\n(تأكد من وجود assets/pages/$pageNumber.png)',
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.grey),
          ),
        );
      },
    );
  }
}
