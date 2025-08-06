import 'package:flutter/material.dart';

class BlogPost {
  final String id;
  final String title;
  final String author;
  final DateTime date;
  final String content;
  final String category;
  final String readTime;
  final bool isBookmarked;
  final String imageUrl;
  final Color categoryColor;
  final String featuredImage;
  final Color themeColor;
  final String estimatedReadTime;

  BlogPost({
    required this.id,
    required this.title,
    required this.author,
    required this.date,
    required this.content,
    required this.category,
    required this.readTime,
    required this.isBookmarked,
    required this.imageUrl,
    required this.categoryColor,
    this.featuredImage = '',
    this.themeColor = Colors.blue,
    this.estimatedReadTime = '3 min read',
  });
}