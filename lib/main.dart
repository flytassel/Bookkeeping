import 'package:flutter/material.dart';
import 'services/feishu_service.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '记账本',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.teal),
        useMaterial3: true,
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

  Future<void> _showAddRecordDialog() async {
    if (_tableId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('未连接到飞书数据表')),
      );
      return;
    }

    final Map<String, TextEditingController> controllers = {};
    for (var field in _fields) {
      // 过滤掉自动生成的字段（如 ID、创建时间等）
      if (field['type'] != 1001 && field['type'] != 1005) {
        controllers[field['field_name']] = TextEditingController();
      }
    }

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('新增记账记录'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: controllers.entries.map((e) {
              return TextField(
                controller: e.value,
                decoration: InputDecoration(labelText: e.key),
              );
            }).toList(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('取消'),
          ),
          ElevatedButton(
            onPressed: () async {
              final Map<String, dynamic> recordFields = {};
              controllers.forEach((key, controller) {
                if (controller.text.isNotEmpty) {
                  // 简单处理：尝试将数字字符串转换为数字
                  final value = double.tryParse(controller.text) ?? controller.text;
                  recordFields[key] = value;
                }
              });

              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('正在提交到飞书...')),
              );

              try {
                await _feishuService.addRecord(_tableId!, recordFields);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('提交成功！')),
                );
                _initFeishu(); // 重新加载数据
              } catch (e) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('提交失败: $e')),
                );
              }
            },
            child: const Text('提交'),
          ),
        ],
      ),
    );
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
                                final category = record['分类']?['text'] ?? record['分类'] ?? '无分类';
                                final amount = record['流水'] ?? record['金额'] ?? 0;
                                final dateStr = record['日期'] != null
                                    ? DateTime.fromMillisecondsSinceEpoch(record['日期'])
                                        .toString()
                                        .split(' ')[0]
                                    : '无日期';
                                final remark = record['备注'] ?? '';
                                final type = record['收支']?['text'] ?? record['收支'] ?? '';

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
