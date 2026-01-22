import 'package:flutter/material.dart';
import 'services/feishu_service.dart';
import 'pages/add_record_page.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '记账本',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.teal),
        useMaterial3: true,
        fontFamily: 'SimHei',
      ),
      home: const MyHomePage(),
    );
  }
}

class MyHomePage extends StatefulWidget {
  const MyHomePage({super.key});

  @override
  State<MyHomePage> createState() => _MyHomePageState();
}

class _MyHomePageState extends State<MyHomePage> {
  int _selectedIndex = 0;
  final FeishuService _feishuService = FeishuService();
  String? _tableId;
  List<Map<String, dynamic>> _fields = [];
  List<Map<String, dynamic>> _records = [];
  bool _isLoading = true;
  String _statusMessage = '正在连接飞书...';

  @override
  void initState() {
    super.initState();
    _initFeishu();
  }

  Future<void> _initFeishu() async {
    setState(() {
      _isLoading = true;
      _statusMessage = '正在同步飞书数据...';
    });
    try {
      final tables = await _feishuService.getTables();
      if (tables.isNotEmpty) {
        _tableId = tables.first['table_id'];
        _fields = await _feishuService.getFields(_tableId!);
        _records = await _feishuService.getRecords(_tableId!);
        setState(() {
          _isLoading = false;
          _statusMessage = '已同步: ${tables.first['name']} (${_records.length} 条记录)';
        });
      } else {
        setState(() {
          _isLoading = false;
          _statusMessage = '未找到数据表，请检查机器人权限';
        });
      }
    } catch (e) {
      setState(() {
        _isLoading = false;
        _statusMessage = '同步失败: $e';
      });
    }
  }

  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
    Navigator.pop(context);
  }

  bool _isNavigating = false;
  Future<void> _showAddRecordDialog() async {
    if (_isNavigating || _tableId == null) {
      if (_tableId == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('未连接到飞书数据表')),
        );
      }
      return;
    }

    setState(() => _isNavigating = true);

    try {
      final result = await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => AddRecordPage(
            feishuService: _feishuService,
            tableId: _tableId!,
          ),
        ),
      );

      if (result == true) {
        _initFeishu(); // 刷新数据
      }
    } finally {
      if (mounted) {
        setState(() => _isNavigating = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('记账本'),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _initFeishu,
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _selectedIndex == 0
              ? Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(16),
                      color: Theme.of(context).colorScheme.surfaceVariant,
                      child: Row(
                        children: [
                          const Icon(Icons.sync),
                          const SizedBox(width: 8),
                          Expanded(child: Text(_statusMessage)),
                        ],
                      ),
                    ),
                    Expanded(
                      child: _records.isEmpty
                          ? const Center(child: Text('暂无记录'))
                          : ListView.builder(
                              itemCount: _records.length,
                              itemBuilder: (context, index) {
                                final record = _records[index]['fields'];
                                // 安全处理分类获取
                                String category = '无分类';
                                final rawCategory = record['分类'];
                                if (rawCategory != null) {
                                  if (rawCategory is Map) {
                                    category = rawCategory['text']?.toString() ?? '无分类';
                                  } else {
                                    category = rawCategory.toString();
                                  }
                                }

                                // 安全处理金额获取
                                dynamic amount = 0;
                                final rawAmount = record['流水'] ?? record['金额'];
                                if (rawAmount != null) {
                                  if (rawAmount is Map) {
                                    amount = rawAmount['text'] ?? 0;
                                  } else {
                                    amount = rawAmount;
                                  }
                                }
                                
                                // 安全处理日期转换
                                DateTime? date;
                                final rawDate = record['日期'];
                                if (rawDate != null) {
                                  if (rawDate is int) {
                                    date = DateTime.fromMillisecondsSinceEpoch(rawDate);
                                  } else if (rawDate is String) {
                                    final parsed = int.tryParse(rawDate);
                                    if (parsed != null) {
                                      date = DateTime.fromMillisecondsSinceEpoch(parsed);
                                    }
                                  }
                                }
                                final dateStr = date != null
                                    ? date.toString().split(' ')[0]
                                    : '无日期';
                                    
                                final remark = record['备注'] ?? '';
                                
                                // 安全处理收支类型获取
                                String type = '';
                                final rawType = record['收支'];
                                if (rawType != null) {
                                  if (rawType is Map) {
                                    type = rawType['text']?.toString() ?? '';
                                  } else {
                                    type = rawType.toString();
                                  }
                                }

                                return Card(
                                  margin: const EdgeInsets.symmetric(
                                      horizontal: 16, vertical: 8),
                                  child: ListTile(
                                    leading: CircleAvatar(
                                      backgroundColor: type == '收入'
                                          ? Colors.green.withOpacity(0.2)
                                          : Colors.red.withOpacity(0.2),
                                      child: Icon(
                                        type == '收入'
                                            ? Icons.add_circle_outline
                                            : Icons.remove_circle_outline,
                                        color: type == '收入'
                                            ? Colors.green
                                            : Colors.red,
                                      ),
                                    ),
                                    title: Text('$category - $amount'),
                                    subtitle: Text('$dateStr ${remark.isNotEmpty ? "\n$remark" : ""}'),
                                    trailing: const Icon(Icons.chevron_right),
                                    isThreeLine: remark.isNotEmpty,
                                  ),
                                );
                              },
                            ),
                    ),
                  ],
                )
              : _selectedIndex == 1
                  ? const Center(child: Text('统计 - 图表分析'))
                  : const Center(child: Text('设置 - 应用偏好')),
      drawer: NavigationDrawer(
        selectedIndex: _selectedIndex,
        onDestinationSelected: _onItemTapped,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(28, 16, 16, 10),
            child: Text(
              '菜单',
              style: Theme.of(context).textTheme.titleSmall,
            ),
          ),
          const NavigationDrawerDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: Text('主页'),
          ),
          const NavigationDrawerDestination(
            icon: Icon(Icons.bar_chart_outlined),
            selectedIcon: Icon(Icons.bar_chart),
            label: Text('统计'),
          ),
          const Divider(indent: 28, endIndent: 28),
          const NavigationDrawerDestination(
            icon: Icon(Icons.settings_outlined),
            selectedIcon: Icon(Icons.settings),
            label: Text('设置'),
          ),
        ],
      ),
      floatingActionButton: _selectedIndex == 0
          ? FloatingActionButton(
              onPressed: _showAddRecordDialog,
              tooltip: '添加记账',
              child: const Icon(Icons.add),
            )
          : null,
    );
  }
}
