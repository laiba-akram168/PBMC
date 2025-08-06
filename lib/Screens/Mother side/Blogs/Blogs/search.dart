import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../../../../model/BlogPost.dart';
import 'Blog_Detail.dart';

class BlogSearchDelegate extends SearchDelegate<String> {
  final List<String> searchHistory;
  final List<BlogPost> allPosts;

  BlogSearchDelegate({required this.searchHistory, required this.allPosts});

  @override
  List<Widget> buildActions(BuildContext context) => [
    AnimatedOpacity(
      opacity: query.isNotEmpty ? 1.0 : 0.0,
      duration: Duration(milliseconds: 200),
      child: IconButton(
        icon: Icon(Icons.clear),
        onPressed: () => query = '',
      ),
    ),
  ];

  @override
  Widget buildLeading(BuildContext context) => IconButton(
    icon: Icon(Icons.arrow_back),
    onPressed: () => close(context, ''),
  );

  @override
  Widget buildResults(BuildContext context) {
    final results = allPosts.where((post) =>
    post.title.toLowerCase().contains(query.toLowerCase()) ||
        post.content.toLowerCase().contains(query.toLowerCase()) ||
        post.category.toLowerCase().contains(query.toLowerCase()));

    return results.isEmpty
        ? Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.search_off, size: 48, color: Colors.grey[400]),
          SizedBox(height: 16),
          Text(
            'No results found for "$query"',
            style: TextStyle(fontSize: 18, color: Colors.grey[600]),
          ),
          SizedBox(height: 8),
          Text(
            'Try different keywords',
            style: TextStyle(fontSize: 14, color: Colors.grey[500]),
          ),
        ],
      ),
    )
        : ListView.builder(
      itemCount: results.length,
      itemBuilder: (context, index) {
        final post = results.elementAt(index);
        return ListTile(
          leading: Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: post.categoryColor.withOpacity(0.2),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Center(
              child: Icon(
                _getTopicIcon(post.category),
                size: 20,
                color: post.categoryColor,
              ),
            ),
          ),
          title: Text(post.title),
          subtitle: Text(post.category),
          trailing: Text(post.readTime),
          onTap: () {
            close(context, '');
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => BlogDetailScreen(post: post),
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget buildSuggestions(BuildContext context) {
    final suggestions = query.isEmpty
        ? searchHistory
        : [
      'Postpartum $query',
      '$query recovery',
      'Managing $query',
      '$query after birth',
      '$query symptoms',
      'Treating $query',
    ].where((s) => s.toLowerCase().contains(query.toLowerCase())).toList();

    return ListView.builder(
      itemCount: suggestions.length,
      itemBuilder: (context, index) {
        final suggestion = suggestions[index];
        return ListTile(
          leading: query.isEmpty
              ? Icon(Icons.history, color: Colors.grey[500])
              : Icon(Icons.search, color: Colors.grey[500]),
          title: RichText(
            text: TextSpan(
              text: suggestion.substring(0, query.length),
              style: TextStyle(
                color: Theme.of(context).primaryColor,
                fontWeight: FontWeight.bold,
              ),
              children: [
                TextSpan(
                  text: suggestion.substring(query.length),
                  style: TextStyle(color: Colors.grey[600]),
                ),
              ],
            ),
          ),
          onTap: () {
            query = suggestion;
            if (!searchHistory.contains(suggestion)) {
              searchHistory.insert(0, suggestion);
              if (searchHistory.length > 5) {
                searchHistory.removeLast();
              }
            }
            showResults(context);
          },
        );
      },
    );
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
}