import 'package:flutter/material.dart';
import '../services/feishu_service.dart';

class AddRecordPage extends StatefulWidget {
  final FeishuService feishuService;
  final String tableId;

  const AddRecordPage({
    super.key,
    required this.feishuService,
    required this.tableId,
  });

  @override
  State<AddRecordPage> createState() => _AddRecordPageState();
}

class _AddRecordPageState extends State<AddRecordPage> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  String _amount = '0.00';
  String _selectedCategory = '早餐';
  final TextEditingController _remarkController = TextEditingController();
  
  final List<String> _expenseCategories = [
    '早餐', '午餐', '晚餐', '夜宵',
    '买菜原料', '饮料', '水果', '公交',
    '打车', '生活用品', '水电燃气', '住宿房租'
  ];

  final List<String> _incomeCategories = [
    '工资', '兼职', '理财', '红包', '其他'
  ];

  final Map<String, IconData> _categoryIcons = {
    '早餐': Icons.restaurant,
    '午餐': Icons.lunch_dining,
    '晚餐': Icons.dinner_dining,
    '夜宵': Icons.nightlife,
    '买菜原料': Icons.shopping_basket,
    '饮料': Icons.local_drink,
    '水果': Icons.apple,
    '公交': Icons.bus_alert,
    '打车': Icons.local_taxi,
    '生活用品': Icons.shopping_bag,
    '水电燃气': Icons.lightbulb,
    '住宿房租': Icons.home,
    '工资': Icons.payments,
    '兼职': Icons.work,
    '理财': Icons.trending_up,
    '红包': Icons.card_giftcard,
    '其他': Icons.more_horiz,
  };

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _tabController.addListener(() {
      setState(() {
        _selectedCategory = _tabController.index == 0 ? _expenseCategories[0] : _incomeCategories[0];
      });
    });
  }

  void _onKeyPress(String value) {
    setState(() {
      if (value == 'delete') {
        if (_amount.length > 1) {
          _amount = _amount.substring(0, _amount.length - 1);
          if (_amount == '0.' || _amount == '') _amount = '0.00';
        } else {
          _amount = '0.00';
        }
      } else if (value == '.') {
        if (!_amount.contains('.')) {
          _amount += '.';
        }
      } else {
        if (_amount == '0.00') {
          if (value == '0' || value == '00') return;
          _amount = value;
        } else {
          // 限制小数点后两位
          if (_amount.contains('.')) {
            final parts = _amount.split('.');
            if (parts[1].length + value.length <= 2) {
              _amount += value;
            }
          } else {
            _amount += value;
          }
        }
      }
    });
  }

  Future<void> _saveRecord() async {
    final double amountValue = double.tryParse(_amount) ?? 0.0;
    if (amountValue <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('请输入有效金额')),
      );
      return;
    }

    final String type = _tabController.index == 0 ? '支出' : '收入';
    
    // 构造飞书记录数据
    final Map<String, dynamic> recordFields = {
      '备注': _remarkController.text,
      '日期': DateTime.now().millisecondsSinceEpoch,
      '分类': _selectedCategory,
      '金额': amountValue,
      '收支': type,
    };

    try {
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => const Center(child: CircularProgressIndicator()),
      );

      await widget.feishuService.addRecord(widget.tableId, recordFields);
      
      if (mounted) {
        Navigator.pop(context); // 关闭 loading
        Navigator.pop(context, true); // 返回主页并通知需要刷新
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('保存成功')),
        );
      }
    } catch (e) {
      if (mounted) {
        Navigator.pop(context); // 关闭 loading
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('保存失败: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final categories = _tabController.index == 0 ? _expenseCategories : _incomeCategories;

    return Scaffold(
      resizeToAvoidBottomInset: false, // 防止键盘弹出时挤压布局
      appBar: AppBar(
        title: const Text('记账'),
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(text: '支出'),
            Tab(text: '收入'),
          ],
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            // 金额显示区域
            Container(
              padding: const EdgeInsets.all(16),
              alignment: Alignment.centerRight,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      CircleAvatar(
                        backgroundColor: (_tabController.index == 0 ? Colors.red : Colors.green).withOpacity(0.1),
                        child: Icon(
                          _categoryIcons[_selectedCategory] ?? Icons.category,
                          color: _tabController.index == 0 ? Colors.red : Colors.green,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Text(_selectedCategory, style: const TextStyle(fontSize: 18)),
                    ],
                  ),
                  Text(
                    _amount,
                    style: TextStyle(
                      fontSize: 36,
                      fontWeight: FontWeight.bold,
                      color: _tabController.index == 0 ? Colors.redAccent : Colors.green,
                    ),
                  ),
                ],
              ),
            ),
            
            // 分类网格
            Expanded(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('常用类别', style: TextStyle(color: Colors.grey, fontSize: 12)),
                    const SizedBox(height: 8),
                    Expanded(
                      child: GridView.builder(
                        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 4,
                          childAspectRatio: 1.0,
                          crossAxisSpacing: 8,
                          mainAxisSpacing: 8,
                        ),
                        itemCount: categories.length,
                        itemBuilder: (context, index) {
                          final cat = categories[index];
                          final isSelected = _selectedCategory == cat;
                          return GestureDetector(
                            onTap: () => setState(() => _selectedCategory = cat),
                            child: Container(
                              decoration: BoxDecoration(
                                color: isSelected ? Colors.teal.withOpacity(0.1) : Colors.grey[100],
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: isSelected ? Colors.teal : Colors.transparent,
                                ),
                              ),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    _categoryIcons[cat] ?? Icons.category,
                                    size: 18,
                                    color: isSelected ? Colors.teal : Colors.black54,
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    cat,
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: isSelected ? Colors.teal : Colors.black87,
                                      fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                    
                    // 备注
                    TextField(
                      controller: _remarkController,
                      style: const TextStyle(fontSize: 14),
                      decoration: const InputDecoration(
                        hintText: '备注...',
                        isDense: true,
                        contentPadding: EdgeInsets.symmetric(vertical: 8),
                        border: InputBorder.none,
                        prefixIcon: Icon(Icons.notes, size: 18),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // 数字键盘
            Container(
              color: Colors.white,
              height: 220, // 稍微降低键盘高度以适应更多机型
              child: Row(
                children: [
                // 左侧 3x4 数字键
                Expanded(
                  flex: 3,
                  child: Column(
                    children: [
                      Expanded(
                        child: Row(
                          children: [
                            _buildKey('1'), _buildKey('2'), _buildKey('3'),
                          ],
                        ),
                      ),
                      Expanded(
                        child: Row(
                          children: [
                            _buildKey('4'), _buildKey('5'), _buildKey('6'),
                          ],
                        ),
                      ),
                      Expanded(
                        child: Row(
                          children: [
                            _buildKey('7'), _buildKey('8'), _buildKey('9'),
                          ],
                        ),
                      ),
                      Expanded(
                        child: Row(
                          children: [
                            _buildKey('.'), _buildKey('0'), _buildKey('00'),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                // 右侧功能键
                Expanded(
                  flex: 1,
                  child: Column(
                    children: [
                      Expanded(child: _buildKey('delete', icon: Icons.backspace_outlined)),
                      Expanded(
                        child: InkWell(
                          onTap: () {}, // 占位：再记
                          child: Container(
                            decoration: BoxDecoration(
                              border: Border.all(color: Colors.grey[200]!, width: 0.5),
                            ),
                            alignment: Alignment.center,
                            child: const Text('再记', style: TextStyle(fontSize: 16)),
                          ),
                        ),
                      ),
                      Expanded(
                        flex: 2,
                        child: InkWell(
                          onTap: _saveRecord,
                          child: Container(
                            color: Colors.blue,
                            alignment: Alignment.center,
                            child: const Text(
                              '保存',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildKey(String value, {IconData? icon}) {
    return Expanded(
      child: InkWell(
        onTap: () => _onKeyPress(value),
        child: Container(
          height: 60,
          decoration: BoxDecoration(
            border: Border.all(color: Colors.grey[300]!, width: 0.5),
          ),
          alignment: Alignment.center,
          child: icon != null 
            ? Icon(icon)
            : Text(value, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w500)),
        ),
      ),
    );
  }
}
