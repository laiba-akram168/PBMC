import 'dart:ui';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../model/BlogPost.dart';
import 'blog_home_screen.dart';

class BlogDetailScreen extends StatelessWidget {
  final BlogPost post;

  const BlogDetailScreen({required this.post});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final size = MediaQuery.of(context).size;

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: size.height * 0.3,
            floating: false,
            pinned: true,
            flexibleSpace: FlexibleSpaceBar(
              background: Hero(
                tag: 'article_${post.id}',
                child: Container(
                  decoration: BoxDecoration(
                    color: post.categoryColor.withOpacity(0.2),
                    image: DecorationImage(
                      image: AssetImage(post.imageUrl),
                      fit: BoxFit.cover,
                    ),
                  ),
                  child: Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.bottomCenter,
                        end: Alignment.topCenter,
                        colors: [
                          Colors.black.withOpacity(0.6),
                          Colors.transparent,
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: EdgeInsets.symmetric(
                            horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: post.categoryColor.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          post.category,
                          style: TextStyle(
                            fontSize: 14,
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
                  SizedBox(height: 16),
                  Text(
                    post.title,
                    style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.w800,
                      height: 1.3,
                    ),
                  ),
                  SizedBox(height: 24),
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 20,
                        backgroundColor: post.categoryColor.withOpacity(0.2),
                        child: Text(
                          post.author[0],
                          style: TextStyle(
                              color: post.categoryColor,
                              fontWeight: FontWeight.bold),
                        ),
                      ),
                      SizedBox(width: 12),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            post.author,
                            style: TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: 16),
                          ),
                          Text(
                            '${DateFormat('MMM d, yyyy').format(post.date)} • ${post.readTime} read',
                            style: TextStyle(
                                color: Colors.grey[600],
                                fontSize: 14),
                          ),
                        ],
                      ),
                    ],
                  ),
                  SizedBox(height: 32),
                  Text(
                    post.content,
                    style: TextStyle(
                      fontSize: 16,
                      height: 1.8,
                      color: Colors.grey[800],
                    ),
                  ),
                  SizedBox(height: 40),
                  Text(
                    'Key Takeaways',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      color: post.categoryColor,
                    ),
                  ),
                  SizedBox(height: 16),
                  _buildKeyTakeaway(
                      '1. Recovery takes time - be patient with your body'),
                  _buildKeyTakeaway(
                      '2. Proper nutrition accelerates healing'),
                  _buildKeyTakeaway(
                      '3. Mental health is as important as physical recovery'),
                  SizedBox(height: 40),
                  Text(
                    'References',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      color: post.categoryColor,
                    ),
                  ),
                  SizedBox(height: 16),
                  Text(
                    '1. ACOG (2023) Postpartum Care Guidelines\n'
                        '2. Journal of Postpartum Medicine, Vol. 12\n'
                        '3. NIH Research on Maternal Health\n'
                        '4. World Health Organization Recommendations',
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.grey[600],
                      height: 1.8,
                    ),
                  ),
                  SizedBox(height: 60),
                ],
              ),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: post.categoryColor,
        child: Icon(Icons.share, color: Colors.white),
        onPressed: () {
          // Share functionality
        },
      ),
    );
  }

  Widget _buildKeyTakeaway(String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.check_circle, color: Colors.green, size: 20),
          SizedBox(width: 12),
          Expanded(
            child: Text(
                text,
                style: TextStyle(fontSize: 16, height: 1.5)),
          ),
        ],
      ),
    );
  }
}