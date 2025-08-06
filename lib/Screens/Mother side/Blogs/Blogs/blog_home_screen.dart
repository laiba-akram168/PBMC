

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:intl/intl.dart';

import '../../../../model/BlogPost.dart';

class PostpartumBlogHomeScreen extends StatefulWidget {
  @override
  _PostpartumBlogHomeScreenState createState() => _PostpartumBlogHomeScreenState();
}

class _PostpartumBlogHomeScreenState extends State<PostpartumBlogHomeScreen> {
  final List<BlogPost> _featuredPosts = [
    BlogPost(
      id: '1',
      title: 'Understanding Postpartum Depression',
      author: 'Dr. Sarah Johnson',
      date: DateTime.now().subtract(Duration(days: 2)),
      content: 'Comprehensive guide to recognizing and managing postpartum depression...',
      category: 'Mental Health',
      readTime: '8 min',
      isBookmarked: false,
      imageUrl: 'assets/depression.jpg',
      categoryColor: Color(0xFF8E44AD),
    ),
    BlogPost(
      id: '2',
      title: 'Essential Self-Care for New Mothers',
      author: 'Nurse Practitioner Lisa Wong',
      date: DateTime.now().subtract(Duration(days: 5)),
      content: 'Practical self-care strategies for postpartum recovery...',
      category: 'Self-Care',
      readTime: '6 min',
      isBookmarked: true,
      imageUrl: 'assets/self_care.jpg',
      categoryColor: Color(0xFF3498DB),
    ),
  ];

  final List<Map<String, dynamic>> _categories = [
    {
      'title': 'Mental Health',
      'subtopics': ['Depression', 'Anxiety', 'Self-Care'],
      'color': Color(0xFF8E44AD),
      'icon': Icons.psychology,
    },
    {
      'title': 'Nutrition',
      'subtopics': ['Diet', 'Superfoods', 'Meal Plans'],
      'color': Color(0xFF2ECC71),
      'icon': Icons.restaurant,
    },
    {
      'title': 'Relationships',
      'subtopics': ['Partner', 'Family', 'Social Life'],
      'color': Color(0xFFE74C3C),
      'icon': Icons.people,
    },
    {
      'title': 'Physical Recovery',
      'subtopics': ['Healing', 'Exercise', 'Pelvic Health'],
      'color': Color(0xFF3498DB),
      'icon': Icons.healing,
    },
    {
      'title': 'Baby Care',
      'subtopics': ['Sleep', 'Feeding', 'Development'],
      'color': Color(0xFFF39C12),
      'icon': Icons.child_care,
    },
    {
      'title': 'Work & Life',
      'subtopics': ['Career', 'Finances', 'Time Management'],
      'color': Color(0xFF16A085),
      'icon': Icons.work,
    },
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: Text(
          'Postpartum Support',
          style: TextStyle(
            fontFamily: 'Montserrat',
            fontWeight: FontWeight.w600,
            color: Colors.white,
          ),
        ),
        centerTitle: true,
        backgroundColor: Color(0xFF51395E),
        elevation: 0,
        actions: [
          IconButton(
            icon: Icon(Icons.search),
            onPressed: () {},
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 16.h),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Welcome Section
            Container(
              width: double.infinity,
              padding: EdgeInsets.all(16.w),
              decoration: BoxDecoration(
                color: Color(0xFFF5E6FF),
                borderRadius: BorderRadius.circular(12.r),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Welcome Back!',
                    style: TextStyle(
                      fontSize: 20.sp,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF51395E),
                    ),
                  ),
                  SizedBox(height: 8.h),
                  Text(
                    'Explore resources for your postpartum journey',
                    style: TextStyle(
                      fontSize: 14.sp,
                      color: Colors.grey[700],
                    ),
                  ),
                ],
              ),
            ),

            SizedBox(height: 24.h),

            // Categories Section
            Text(
              'Explore Topics',
              style: TextStyle(
                fontSize: 18.sp,
                fontWeight: FontWeight.bold,
                color: Colors.black87,
              ),
            ),
            SizedBox(height: 16.h),

            GridView.builder(
              shrinkWrap: true,
              physics: NeverScrollableScrollPhysics(),
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                childAspectRatio: 1.1,
                crossAxisSpacing: 16.w,
                mainAxisSpacing: 16.h,
              ),
              itemCount: _categories.length,
              itemBuilder: (context, index) {
                final category = _categories[index];
                return _buildCategoryCard(
                  context,
                  category['title'] as String,
                  category['icon'] as IconData,
                  category['color'] as Color,
                  category['subtopics'] as List<String>,
                );
              },
            ),

            SizedBox(height: 24.h),

            // Featured Articles
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Featured Articles',
                  style: TextStyle(
                    fontSize: 18.sp,
                    fontWeight: FontWeight.bold,
                    color: Colors.black87,
                  ),
                ),
                TextButton(
                  onPressed: () {},
                  child: Text(
                    'See All',
                    style: TextStyle(
                      color: Color(0xFF8A6A9B),
                    ),
                  ),
                ),
              ],
            ),
            SizedBox(height: 16.h),

            ListView.builder(
              shrinkWrap: true,
              physics: NeverScrollableScrollPhysics(),
              itemCount: _featuredPosts.length,
              itemBuilder: (context, index) {
                return _buildFeaturedArticle(_featuredPosts[index], context);
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCategoryCard(
      BuildContext context, String title, IconData icon, Color color, List<String> subtopics) {
    return InkWell(
      borderRadius: BorderRadius.circular(12.r),
      onTap: () {
        // Navigate to category screen
      },
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12.r),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 8,
              offset: Offset(0, 4),
            ),
          ],
        ),
        child: Padding(
          padding: EdgeInsets.all(12.w),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: EdgeInsets.all(8.w),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: color, size: 24.sp),
              ),
              SizedBox(height: 12.h),
              Text(
                title,
                style: TextStyle(
                  fontSize: 16.sp,
                  fontWeight: FontWeight.w600,
                  color: Colors.black87,
                ),
              ),
              SizedBox(height: 8.h),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: subtopics
                    .map((subtopic) => Padding(
                  padding: EdgeInsets.only(bottom: 4.h),
                  child: Text(
                    '• $subtopic',
                    style: TextStyle(
                      fontSize: 12.sp,
                      color: Colors.grey[600],
                    ),
                  ),
                ))
                    .toList(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFeaturedArticle(BlogPost post, BuildContext context) {
    return Container(
      margin: EdgeInsets.only(bottom: 16.h),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12.r),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 8,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.vertical(top: Radius.circular(12.r)),
            child: Container(
              height: 150.h,
              width: double.infinity,
              color: post.categoryColor.withOpacity(0.1),
              child: Center(
                child: Icon(
                  Icons.article,
                  size: 50.sp,
                  color: post.categoryColor,
                ),
              ),
            ),
          ),
          Padding(
            padding: EdgeInsets.all(16.w),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: EdgeInsets.symmetric(
                          horizontal: 12.w, vertical: 6.h),
                      decoration: BoxDecoration(
                        color: post.categoryColor.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(20.r),
                      ),
                      child: Text(
                        post.category,
                        style: TextStyle(
                          fontSize: 12.sp,
                          fontWeight: FontWeight.w600,
                          color: post.categoryColor,
                        ),
                      ),
                    ),
                    Spacer(),
                    IconButton(
                      icon: Icon(
                        post.isBookmarked
                            ? Icons.bookmark
                            : Icons.bookmark_border,
                        color: post.isBookmarked
                            ? post.categoryColor
                            : Colors.grey[400],
                      ),
                      onPressed: () {
                        // Handle bookmark
                      },
                    ),
                  ],
                ),
                SizedBox(height: 12.h),
                Text(
                  post.title,
                  style: TextStyle(
                    fontSize: 18.sp,
                    fontWeight: FontWeight.w700,
                    color: Colors.black87,
                    height: 1.4,
                  ),
                ),
                SizedBox(height: 16.h),
                Row(
                  children: [
                    CircleAvatar(
                      radius: 16.r,
                      backgroundColor: post.categoryColor.withOpacity(0.2),
                      child: Text(
                        post.author[0],
                        style: TextStyle(
                            color: post.categoryColor,
                            fontWeight: FontWeight.bold),
                      ),
                    ),
                    SizedBox(width: 12.w),
                    Expanded(
                      child: Text(
                        post.author,
                        style: TextStyle(
                          fontSize: 14.sp,
                          color: Colors.grey[600],
                        ),
                      ),
                    ),
                    Text(
                      '${post.readTime} • ${DateFormat('MMM d').format(post.date)}',
                      style: TextStyle(
                        color: Colors.grey[500],
                        fontSize: 12.sp,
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
}