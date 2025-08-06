import 'dart:math';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../model/BlogPost.dart';
import 'Blog_Detail.dart';
import 'blog_home_screen.dart';

class TopicBlogScreen extends StatelessWidget {
  final String topic;
  final List<String> subtopics;

  const TopicBlogScreen({required this.topic, required this.subtopics});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = _getTopicColor(topic);

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 200,
            floating: false,
            pinned: true,
            flexibleSpace: FlexibleSpaceBar(
              title: Text(topic,
                  style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700)),
              background: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      color.withOpacity(0.8),
                      color.withOpacity(0.4),
                    ],
                  ),
                ),
                child: Center(
                  child: Icon(
                    _getTopicIcon(topic),
                    size: 60,
                    color: Colors.white.withOpacity(0.3),
                  ),
                ),
              ),
            ),
          ),
          SliverPadding(
            padding: EdgeInsets.all(24),
            sliver: SliverList(
              delegate: SliverChildBuilderDelegate(
                    (context, index) {
                  final posts = _generatePostsForTopic(topic, subtopics);
                  final post = posts[index];
                  return Padding(
                    padding: EdgeInsets.only(bottom: 16),
                    child: _buildTopicArticleCard(post, context),
                  );
                },
                childCount: subtopics.length,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Color _getTopicColor(String topic) {
    switch (topic) {
      case 'Mental Health':
        return Color(0xFF9C27B0);
      case 'Physical Recovery':
        return Color(0xFF2196F3);
      case 'Nutrition':
        return Color(0xFF4CAF50);
      case 'Baby Care':
        return Color(0xFFFF9800);
      case 'Relationships':
        return Color(0xFFF44336);
      case 'Work & Life':
        return Color(0xFF009688);
      default:
        return Color(0xFF607D8B);
    }
  }

  IconData _getTopicIcon(String topic) {
    switch (topic) {
      case 'Mental Health':
        return Icons.psychology;
      case 'Physical Recovery':
        return Icons.healing;
      case 'Nutrition':
        return Icons.restaurant;
      case 'Baby Care':
        return Icons.child_care;
      case 'Relationships':
        return Icons.people;
      case 'Work & Life':
        return Icons.work;
      default:
        return Icons.article;
    }
  }

  List<BlogPost> _generatePostsForTopic(String topic, List<String> subtopics) {
    return subtopics.map((subtopic) {
      return BlogPost(
        id: '${topic}_$subtopic',
        title: '$topic: $subtopic',
        author: _getRandomAuthor(),
        date: DateTime.now()
            .subtract(Duration(days: Random().nextInt(30))),
        content: 'Detailed content about $subtopic in the context of $topic...',
        category: topic,
        readTime: '${5 + Random().nextInt(10)} min',
        isBookmarked: false,
        imageUrl: 'assets/${topic.toLowerCase()}_${subtopic.toLowerCase()}.jpg',
        categoryColor: _getTopicColor(topic),
      );
    }).toList();
  }

  String _getRandomAuthor() {
    final authors = [
      'Dr. Sarah Johnson',
      'Prof. Michael Chen',
      'Nurse Practitioner Lisa Wong',
      'Dr. David Miller',
      'Therapist Emma Garcia'
    ];
    return authors[Random().nextInt(authors.length)];
  }

  Widget _buildTopicArticleCard(BlogPost post, BuildContext context) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => BlogDetailScreen(post: post),
            ),
          );
        },
        child: Padding(
          padding: EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                post.title,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  height: 1.4,
                ),
              ),
              SizedBox(height: 12),
              Row(
                children: [
                  CircleAvatar(
                    radius: 14,
                    backgroundColor: post.categoryColor.withOpacity(0.2),
                    child: Text(
                      post.author[0],
                      style: TextStyle(
                          fontSize: 12, color: post.categoryColor),
                    ),
                  ),
                  SizedBox(width: 8),
                  Text(
                    post.author,
                    style: TextStyle(fontSize: 14, color: Colors.grey[600]),
                  ),
                  Spacer(),
                  Text(
                    post.readTime,
                    style: TextStyle(fontSize: 12, color: Colors.grey[500]),
                  ),
                ],
              ),
              SizedBox(height: 8),
              Text(
                DateFormat('MMM d, yyyy').format(post.date),
                style: TextStyle(fontSize: 12, color: Colors.grey[500]),
              ),
            ],
          ),
        ),
      ),
    );
  }
}