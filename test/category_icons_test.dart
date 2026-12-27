import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifekit_frontend/core/utils/category_icons.dart';
import 'package:lifekit_frontend/core/widgets/service_cover.dart';

void main() {
  test('categories that used to share a wrong fallback get their own icon', () {
    expect(CategoryIcons.icon('Baby sitters'), Icons.child_care_rounded);
    expect(CategoryIcons.icon('Event Companions'), Icons.celebration_rounded);
    expect(CategoryIcons.icon('Electrical'), Icons.electrical_services_rounded);
    expect(CategoryIcons.icon('Activity Partners'), Icons.groups_rounded);
  });

  test('specific keywords win over generic ones', () {
    expect(CategoryIcons.icon('Mental Health Counselor'), Icons.psychology_rounded);
    expect(CategoryIcons.icon('Health & Wellness'), Icons.spa_rounded);
    expect(CategoryIcons.icon('Wig installation'), Icons.face_retouching_natural_rounded);
    expect(CategoryIcons.icon('Errand Running'), Icons.shopping_bag_outlined);
    expect(CategoryIcons.icon('Toilet installation'), Icons.plumbing_rounded);
  });

  test('translated categories keep their icon', () {
    expect(CategoryIcons.icon('დალაგება'), Icons.auto_awesome_rounded);
    CategoryIcons.learn({
      'categories': [
        {'name': 'დალაგება', 'name_en': 'Cleaning'},
      ],
    });
    expect(CategoryIcons.icon('დალაგება'), CategoryIcons.icon('Cleaning'));
  });

  test('unknown or missing names fall back safely', () {
    expect(CategoryIcons.icon('Something new'), Icons.auto_awesome_rounded);
    expect(CategoryIcons.icon(null), Icons.auto_awesome_rounded);
    expect(CategoryIcons.background('Plumbing').a, lessThan(0.2));
  });

  test('every category gets a line glyph and a soft circle colour', () {
    expect(CategoryIcons.path('Cleaning'), isNot(CategoryIcons.path('Baby sitters')));
    expect(CategoryIcons.path('Something new'), isNotEmpty);
    expect(CategoryIcons.circle('Cleaning').a, 1.0);
    expect(CategoryIcons.cover('Tours'), hasLength(2));
  });

  test('size-label placeholder images count as no photo', () {
    expect(ServiceCover.isPlaceholder('https://via.placeholder.com/400'), isTrue);
    expect(ServiceCover.isPlaceholder(null), isTrue);
    expect(ServiceCover.isPlaceholder('https://x.supabase.co/storage/v1/a.jpg'), isFalse);
    expect(ServiceCover.categoryOf({'service_categories': {'name': 'Tours'}}), 'Tours');
  });
}
