// ===========================================================================
// PDF Template Customization Model
// ===========================================================================
//
// This file contains all customization options for CV and Cover Letter PDF
// templates. Options are organized into logical groups for easy understanding.
// ===========================================================================

import 'package:flutter/material.dart';

// ===========================================================================
// ENUMS - Layout and Style Options
// ===========================================================================

/// Profile photo shape options
enum ProfilePhotoShape {
  circle('Circle', Icons.circle_outlined),
  rounded('Rounded', Icons.rounded_corner),
  square('Square', Icons.crop_square);

  final String displayName;
  final IconData icon;
  const ProfilePhotoShape(this.displayName, this.icon);
}

/// CV Layout modes for the professional template
enum CvLayoutMode {
  modern('Modern', 'Single column with timeline experience', Icons.view_agenda),
  sidebar(
      'Sidebar', 'Info bar at top with contact details', Icons.view_sidebar),
  traditional('Traditional', 'Classic single-column format', Icons.article),
  compact('Compact', 'Dense layout for extensive CVs', Icons.compress);

  final String displayName;
  final String description;
  final IconData icon;
  const CvLayoutMode(this.displayName, this.description, this.icon);
}

/// Experience rendering styles
enum ExperienceStyle {
  timeline('Timeline', 'Dots and connecting lines', Icons.timeline),
  list('List', 'Traditional bullet list', Icons.format_list_bulleted),
  cards('Cards', 'Card-based entries', Icons.credit_card),
  compact('Compact', 'Minimal spacing', Icons.density_small);

  final String displayName;
  final String description;
  final IconData icon;
  const ExperienceStyle(this.displayName, this.description, this.icon);
}

/// Header layout styles
enum HeaderStyle {
  modern('Modern', 'Full-width with accent bar', Icons.view_day),
  clean('Clean', 'Minimal centered design', Icons.center_focus_strong),
  sidebar('Sidebar', 'Name left, contact right', Icons.view_sidebar),
  compact('Compact', 'Single line, space-efficient', Icons.horizontal_rule);

  final String displayName;
  final String description;
  final IconData icon;
  const HeaderStyle(this.displayName, this.description, this.icon);
}

/// Section order presets
enum SectionOrderPreset {
  standard('Standard', 'Profile → Skills → Experience → Education'),
  educationFirst('Education First', 'Best for students and recent graduates'),
  skillsFirst('Skills First', 'Best for technical and specialized roles'),
  experienceFirst('Experience First', 'Best for senior professionals');

  final String displayName;
  final String description;
  const SectionOrderPreset(this.displayName, this.description);
}

/// Margin presets for PDF documents
enum MarginPreset {
  narrow('Narrow', 'Compact margins for more content', 36, 36, 36, 36),
  normal('Normal', 'Standard professional margins', 48, 48, 48, 48),
  wide('Wide', 'More whitespace for clarity', 60, 60, 60, 60),
  asymmetric('Binding', 'Extra left margin for binding', 48, 48, 72, 48);

  final String displayName;
  final String description;
  final double topMargin;
  final double bottomMargin;
  final double leftMargin;
  final double rightMargin;

  const MarginPreset(
    this.displayName,
    this.description,
    this.topMargin,
    this.bottomMargin,
    this.leftMargin,
    this.rightMargin,
  );
}

// ===========================================================================
// SECTION PAGE BREAKS
// ===========================================================================

/// Page break settings for CV sections
///
/// When enabled, a page break is inserted before the section header,
/// moving that section and its content to the next page. This helps
/// control PDF layout in edge cases where content awkwardly splits.
///
/// Page breaks are applied in multi-page layouts (Modern, Traditional, Compact).
/// They have no effect in Two-Column preset (single-page layout).
class SectionPageBreaks {
  /// Whether [section] (a name from [TemplateCustomization.cvSections])
  /// starts on a new page.
  bool isBefore(String section) => switch (section) {
        'experience' => beforeExperience,
        'education' => beforeEducation,
        'languages' => beforeLanguages,
        'skills' => beforeSkills,
        'interests' => beforeInterests,
        _ => false,
      };

  /// Copy with the page break before [section] switched on or off.
  SectionPageBreaks toggled(String section) => switch (section) {
        'experience' => copyWith(beforeExperience: !beforeExperience),
        'education' => copyWith(beforeEducation: !beforeEducation),
        'languages' => copyWith(beforeLanguages: !beforeLanguages),
        'skills' => copyWith(beforeSkills: !beforeSkills),
        'interests' => copyWith(beforeInterests: !beforeInterests),
        _ => this,
      };

  /// Force page break before Experience section
  final bool beforeExperience;

  /// Force page break before Education section
  final bool beforeEducation;

  /// Force page break before Languages section
  final bool beforeLanguages;

  /// Force page break before Skills section
  final bool beforeSkills;

  /// Force page break before Interests section
  final bool beforeInterests;

  const SectionPageBreaks({
    this.beforeExperience = false,
    this.beforeEducation = false,
    this.beforeLanguages = false,
    this.beforeSkills = false,
    this.beforeInterests = false,
  });

  /// Default instance with no page breaks
  static const SectionPageBreaks none = SectionPageBreaks();

  /// Check if any page break is enabled
  bool get hasAnyEnabled =>
      beforeExperience ||
      beforeEducation ||
      beforeLanguages ||
      beforeSkills ||
      beforeInterests;

  /// Convert to JSON for persistence
  Map<String, dynamic> toJson() {
    return {
      'beforeExperience': beforeExperience,
      'beforeEducation': beforeEducation,
      'beforeLanguages': beforeLanguages,
      'beforeSkills': beforeSkills,
      'beforeInterests': beforeInterests,
    };
  }

  /// Create from JSON
  factory SectionPageBreaks.fromJson(Map<String, dynamic>? json) {
    if (json == null) return const SectionPageBreaks();
    return SectionPageBreaks(
      beforeExperience: json['beforeExperience'] as bool? ?? false,
      beforeEducation: json['beforeEducation'] as bool? ?? false,
      beforeLanguages: json['beforeLanguages'] as bool? ?? false,
      beforeSkills: json['beforeSkills'] as bool? ?? false,
      beforeInterests: json['beforeInterests'] as bool? ?? false,
    );
  }

  /// Create a copy with updated values
  SectionPageBreaks copyWith({
    bool? beforeExperience,
    bool? beforeEducation,
    bool? beforeLanguages,
    bool? beforeSkills,
    bool? beforeInterests,
  }) {
    return SectionPageBreaks(
      beforeExperience: beforeExperience ?? this.beforeExperience,
      beforeEducation: beforeEducation ?? this.beforeEducation,
      beforeLanguages: beforeLanguages ?? this.beforeLanguages,
      beforeSkills: beforeSkills ?? this.beforeSkills,
      beforeInterests: beforeInterests ?? this.beforeInterests,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is SectionPageBreaks &&
        other.beforeExperience == beforeExperience &&
        other.beforeEducation == beforeEducation &&
        other.beforeLanguages == beforeLanguages &&
        other.beforeSkills == beforeSkills &&
        other.beforeInterests == beforeInterests;
  }

  @override
  int get hashCode => Object.hash(
        beforeExperience,
        beforeEducation,
        beforeLanguages,
        beforeSkills,
        beforeInterests,
      );
}

// ===========================================================================
// TEMPLATE CUSTOMIZATION CLASS
// ===========================================================================

/// Template customization parameters for PDF templates
///
/// Options are grouped into categories:
/// - **Global**: Affects overall document (spacing, fonts, margins)
/// - **Layout**: Structure and arrangement of content
/// - **Style**: Visual appearance (dividers, icons, headers)
/// - **Visibility**: Show/hide specific elements
class TemplateCustomization {
  // -------------------------------------------------------------------------
  // GLOBAL OPTIONS - Affect entire document
  // -------------------------------------------------------------------------

  /// Scale factor for spacing between elements
  /// Range: 0.8 (compact) to 1.2 (relaxed), default: 1.0
  final double spacingScale;

  /// Scale factor for font sizes
  /// Range: 0.9 (smaller) to 1.1 (larger), default: 1.0
  final double fontSizeScale;

  /// Line height multiplier for body text
  /// Range: 1.2 to 1.6, default: 1.4
  final double lineHeight;

  /// Margin preset for the document
  final MarginPreset marginPreset;

  // -------------------------------------------------------------------------
  // LAYOUT OPTIONS - Structure and arrangement
  // -------------------------------------------------------------------------

  /// Primary layout mode for the CV
  final CvLayoutMode layoutMode;

  /// Enable true two-column single-page layout
  /// When enabled, creates a sidebar (35%) + main content (65%) layout
  final bool useTwoColumnLayout;

  /// Ratio of sidebar width for two-column layouts
  /// Range: 0.25 to 0.40, default: 0.35
  final double sidebarWidthRatio;

  /// Predefined section order
  final SectionOrderPreset sectionOrderPreset;

  /// Custom section order using the names in [cvSections]. Overrides the
  /// layout's default order if set.
  final List<String>? sectionOrder;

  // -------------------------------------------------------------------------
  // STYLE OPTIONS - Visual appearance
  // -------------------------------------------------------------------------

  /// Header layout style
  final HeaderStyle headerStyle;

  /// Experience section rendering style
  final ExperienceStyle experienceStyle;

  /// Show divider lines between sections
  final bool showDividers;

  /// Render section headers in uppercase
  final bool uppercaseHeaders;

  // -------------------------------------------------------------------------
  // VISIBILITY OPTIONS - Show/hide elements
  // -------------------------------------------------------------------------

  /// Show profile photo if available
  final bool showProfilePhoto;

  /// Profile photo shape (circle, rounded, square)
  final ProfilePhotoShape profilePhotoShape;

  /// Custom scale factor for profile photo size
  /// Range: 0.8 to 1.2, default: 1.0
  final double profilePhotoSize;

  /// Show icons next to contact information
  final bool showContactIcons;

  /// Show skill level indicators (beginner/intermediate/expert)
  final bool showSkillLevels;

  /// Show visual proficiency bars for skills
  final bool showProficiencyBars;

  /// Show subject line in cover letters
  final bool showSubject;

  /// Show recipient name and title in cover letters
  final bool showRecipient;

  /// Show greeting line in cover letters
  final bool showGreeting;

  /// Show closing line in cover letters
  final bool showClosing;

  // -------------------------------------------------------------------------
  // LANGUAGE OPTIONS
  // -------------------------------------------------------------------------

  /// Language of the CV content (language code, e.g. 'en', 'de')
  final String language;

  // -------------------------------------------------------------------------
  // PAGE BREAK OPTIONS
  // -------------------------------------------------------------------------

  /// Section page break settings
  /// Controls forced page breaks before specific CV sections
  final SectionPageBreaks sectionPageBreaks;

  // -------------------------------------------------------------------------
  // CONSTRUCTOR
  // -------------------------------------------------------------------------

  const TemplateCustomization({
    // Global
    this.spacingScale = 1.0,
    this.fontSizeScale = 1.0,
    this.lineHeight = 1.4,
    this.marginPreset = MarginPreset.normal,
    // Layout
    this.layoutMode = CvLayoutMode.modern,
    this.useTwoColumnLayout = false,
    this.sidebarWidthRatio = 0.35,
    this.sectionOrderPreset = SectionOrderPreset.standard,
    this.sectionOrder,
    // Style
    this.headerStyle = HeaderStyle.modern,
    this.experienceStyle = ExperienceStyle.timeline,
    this.showDividers = true,
    this.uppercaseHeaders = true,
    // Visibility
    this.showProfilePhoto = true,
    this.profilePhotoShape = ProfilePhotoShape.square,
    this.profilePhotoSize = 1.0,
    this.showContactIcons = true,
    this.showSkillLevels = true,
    this.showProficiencyBars = true,
    this.showSubject = true,
    this.showRecipient = true,
    this.showGreeting = true,
    this.showClosing = true,
    // Language
    this.language = 'en',
    // Page breaks
    this.sectionPageBreaks = const SectionPageBreaks(),
  });

  // -------------------------------------------------------------------------
  // METHODS - JSON Serialization
  // -------------------------------------------------------------------------

  /// Convert to JSON for persistence
  Map<String, dynamic> toJson() {
    return {
      'spacingScale': spacingScale,
      'fontSizeScale': fontSizeScale,
      'lineHeight': lineHeight,
      'marginPreset': marginPreset.name,
      'layoutMode': layoutMode.name,
      'useTwoColumnLayout': useTwoColumnLayout,
      'sidebarWidthRatio': sidebarWidthRatio,
      'sectionOrderPreset': sectionOrderPreset.name,
      'sectionOrder': sectionOrder?.map((e) => e.toString()).toList(),
      'headerStyle': headerStyle.name,
      'experienceStyle': experienceStyle.name,
      'showDividers': showDividers,
      'uppercaseHeaders': uppercaseHeaders,
      'showProfilePhoto': showProfilePhoto,
      'profilePhotoShape': profilePhotoShape.name,
      'profilePhotoSize': profilePhotoSize,
      'showContactIcons': showContactIcons,
      'showSkillLevels': showSkillLevels,
      'showProficiencyBars': showProficiencyBars,
      'showSubject': showSubject,
      'showRecipient': showRecipient,
      'showGreeting': showGreeting,
      'showClosing': showClosing,
      'language': language,
      'sectionPageBreaks': sectionPageBreaks.toJson(),
    };
  }

  /// Create from JSON
  factory TemplateCustomization.fromJson(Map<String, dynamic> json) {
    return TemplateCustomization(
      spacingScale: (json['spacingScale'] as num?)?.toDouble() ?? 1.0,
      fontSizeScale: (json['fontSizeScale'] as num?)?.toDouble() ?? 1.0,
      lineHeight: (json['lineHeight'] as num?)?.toDouble() ?? 1.4,
      marginPreset: MarginPreset.values.firstWhere(
        (e) => e.name == json['marginPreset'],
        orElse: () => MarginPreset.normal,
      ),
      layoutMode: CvLayoutMode.values.firstWhere(
        (e) => e.name == json['layoutMode'],
        orElse: () => CvLayoutMode.modern,
      ),
      useTwoColumnLayout: json['useTwoColumnLayout'] as bool? ?? false,
      sidebarWidthRatio: (json['sidebarWidthRatio'] as num?)?.toDouble() ?? 0.35,
      sectionOrderPreset: SectionOrderPreset.values.firstWhere(
        (e) => e.name == json['sectionOrderPreset'],
        orElse: () => SectionOrderPreset.standard,
      ),
      sectionOrder: _parseSectionOrder(json['sectionOrder']),
      headerStyle: HeaderStyle.values.firstWhere(
        (e) => e.name == json['headerStyle'],
        orElse: () => HeaderStyle.modern,
      ),
      experienceStyle: ExperienceStyle.values.firstWhere(
        (e) => e.name == json['experienceStyle'],
        orElse: () => ExperienceStyle.timeline,
      ),
      showDividers: json['showDividers'] as bool? ?? true,
      uppercaseHeaders: json['uppercaseHeaders'] as bool? ?? true,
      showProfilePhoto: json['showProfilePhoto'] as bool? ?? true,
      profilePhotoShape: ProfilePhotoShape.values.firstWhere(
        (e) => e.name == json['profilePhotoShape'],
        orElse: () => ProfilePhotoShape.square,
      ),
      // Note: 'profilePhotoStyle' key in old JSON is silently ignored
      profilePhotoSize: (json['profilePhotoSize'] as num?)?.toDouble() ?? 1.0,
      showContactIcons: json['showContactIcons'] as bool? ?? true,
      showSkillLevels: json['showSkillLevels'] as bool? ?? true,
      showProficiencyBars: json['showProficiencyBars'] as bool? ?? true,
      showSubject: json['showSubject'] as bool? ?? true,
      showRecipient: json['showRecipient'] as bool? ?? true,
      showGreeting: json['showGreeting'] as bool? ?? true,
      showClosing: json['showClosing'] as bool? ?? true,
      language: _parseLegacyLanguageCode(json['language'] as String?),
      sectionPageBreaks: SectionPageBreaks.fromJson(
        json['sectionPageBreaks'] as Map<String, dynamic>?,
      ),
    );
  }

  /// Maps legacy enum name strings ('english', 'german') to language codes,
  /// and passes modern codes ('en', 'de', custom) through unchanged.
  static String _parseLegacyLanguageCode(String? value) {
    switch (value) {
      case 'english':
        return 'en';
      case 'german':
        return 'de';
      default:
        return value ?? 'en';
    }
  }

  // -------------------------------------------------------------------------
  // FACTORY PRESETS
  // -------------------------------------------------------------------------

  /// Modern preset - Bold magazine-style with full features
  factory TemplateCustomization.modern() => const TemplateCustomization(
        layoutMode: CvLayoutMode.modern,
        headerStyle: HeaderStyle.modern,
        experienceStyle: ExperienceStyle.timeline,
      );

  /// Compact preset - Maximum content per page
  factory TemplateCustomization.compact() => const TemplateCustomization(
        layoutMode: CvLayoutMode.compact,
        headerStyle: HeaderStyle.compact,
        experienceStyle: ExperienceStyle.compact,
        spacingScale: 0.8,
        fontSizeScale: 0.9,
        lineHeight: 1.2,
        marginPreset: MarginPreset.narrow,
        showDividers: false,
        showContactIcons: false,
        showProficiencyBars: false,
      );

  /// Traditional preset - Classic professional style
  factory TemplateCustomization.traditional() => const TemplateCustomization(
        layoutMode: CvLayoutMode.traditional,
        headerStyle: HeaderStyle.clean,
        experienceStyle: ExperienceStyle.list,
        sectionOrderPreset: SectionOrderPreset.experienceFirst,
        showContactIcons: false,
        showSkillLevels: false,
        showProficiencyBars: false,
      );

  /// Two-column preset - Sidebar layout for visual separation
  factory TemplateCustomization.twoColumn() => const TemplateCustomization(
        layoutMode: CvLayoutMode.sidebar,
        headerStyle: HeaderStyle.sidebar,
        experienceStyle: ExperienceStyle.cards,
        useTwoColumnLayout: true,
      );

  // -------------------------------------------------------------------------
  // SECTION ORDER
  // -------------------------------------------------------------------------

  /// All CV sections that can be reordered.
  static const List<String> cvSections = [
    'profile',
    'skills',
    'experience',
    'education',
    'languages',
    'interests',
  ];

  /// Whether the current layout honours a custom section order. The sidebar
  /// layouts place sections in fixed columns.
  bool get supportsSectionOrder =>
      !useTwoColumnLayout && layoutMode != CvLayoutMode.sidebar;

  /// Section order the current layout uses unless the user changed it.
  List<String> get defaultSectionOrder {
    switch (layoutMode) {
      case CvLayoutMode.modern:
        return const [
          'profile',
          'skills',
          'interests',
          'languages',
          'experience',
          'education',
        ];
      case CvLayoutMode.compact:
        return const [
          'profile',
          'skills',
          'languages',
          'interests',
          'experience',
          'education',
        ];
      case CvLayoutMode.sidebar:
      case CvLayoutMode.traditional:
        switch (sectionOrderPreset) {
          case SectionOrderPreset.standard:
          case SectionOrderPreset.skillsFirst:
            return cvSections;
          case SectionOrderPreset.educationFirst:
            return const [
              'profile',
              'education',
              'experience',
              'skills',
              'languages',
              'interests',
            ];
          case SectionOrderPreset.experienceFirst:
            return const [
              'profile',
              'experience',
              'skills',
              'education',
              'languages',
              'interests',
            ];
        }
    }
  }

  /// The order in which CV sections are rendered. Always contains every
  /// section exactly once.
  List<String> get effectiveSectionOrder {
    final custom = sectionOrder;
    if (custom == null) return defaultSectionOrder;
    return <String>{
      ...custom.where(cvSections.contains),
      ...defaultSectionOrder,
    }.toList();
  }

  /// Move a section within the [visible] ones from [from] to [to] (its final
  /// index). Sections that are not visible keep their position.
  TemplateCustomization moveSection(Set<String> visible, int from, int to) {
    final order = effectiveSectionOrder;
    final shown = order.where(visible.contains).toList();
    shown.insert(to, shown.removeAt(from));
    final next = shown.iterator;
    return copyWith(
      sectionOrder: [
        for (final section in order)
          if (visible.contains(section))
            (next..moveNext()).current
          else
            section,
      ],
    );
  }

  /// Reads a stored order. Returns null for missing or malformed values.
  static List<String>? _parseSectionOrder(Object? value) {
    if (value is! List) return null;
    final order = value.whereType<String>().where(cvSections.contains);
    return order.isEmpty ? null : order.toSet().toList();
  }

  // -------------------------------------------------------------------------
  // HELPER METHODS
  // -------------------------------------------------------------------------

  /// Get page margins from preset
  double get pageMarginTop => marginPreset.topMargin;
  double get pageMarginBottom => marginPreset.bottomMargin;
  double get pageMarginLeft => marginPreset.leftMargin;
  double get pageMarginRight => marginPreset.rightMargin;

  /// Check if an option is relevant for the current layout mode
  bool isOptionRelevant(String optionId) {
    switch (optionId) {
      // Two-column specific options
      case 'sidebarWidthRatio':
        return useTwoColumnLayout;

      // Experience style only relevant for non-compact layouts
      case 'experienceStyle':
        return layoutMode != CvLayoutMode.compact;

      // Proficiency bars not useful in compact/traditional
      case 'showProficiencyBars':
        return layoutMode == CvLayoutMode.modern ||
            layoutMode == CvLayoutMode.sidebar;

      // Section order not applicable in two-column (fixed layout)
      case 'sectionOrderPreset':
      case 'sectionOrder':
        return !useTwoColumnLayout;

      // All other options are always relevant
      default:
        return true;
    }
  }

  /// Get list of option IDs that are relevant for current configuration
  List<String> get relevantOptions {
    const allOptions = [
      'spacingScale',
      'fontSizeScale',
      'lineHeight',
      'marginPreset',
      'layoutMode',
      'useTwoColumnLayout',
      'sidebarWidthRatio',
      'sectionOrderPreset',
      'headerStyle',
      'experienceStyle',
      'showDividers',
      'uppercaseHeaders',
      'showProfilePhoto',
      'showContactIcons',
      'showSkillLevels',
      'showProficiencyBars',
    ];
    return allOptions.where(isOptionRelevant).toList();
  }

  // -------------------------------------------------------------------------
  // COPY WITH
  // -------------------------------------------------------------------------

  TemplateCustomization copyWith({
    double? spacingScale,
    double? fontSizeScale,
    double? lineHeight,
    MarginPreset? marginPreset,
    CvLayoutMode? layoutMode,
    bool? useTwoColumnLayout,
    double? sidebarWidthRatio,
    SectionOrderPreset? sectionOrderPreset,
    List<String>? sectionOrder,
    HeaderStyle? headerStyle,
    ExperienceStyle? experienceStyle,
    bool? showDividers,
    bool? uppercaseHeaders,
    bool? showProfilePhoto,
    ProfilePhotoShape? profilePhotoShape,
    double? profilePhotoSize,
    bool? showContactIcons,
    bool? showSkillLevels,
    bool? showProficiencyBars,
    bool? showSubject,
    bool? showRecipient,
    bool? showGreeting,
    bool? showClosing,
    String? language,
    SectionPageBreaks? sectionPageBreaks,
    bool resetSectionOrder = false,
  }) {
    return TemplateCustomization(
      spacingScale: spacingScale ?? this.spacingScale,
      fontSizeScale: fontSizeScale ?? this.fontSizeScale,
      lineHeight: lineHeight ?? this.lineHeight,
      marginPreset: marginPreset ?? this.marginPreset,
      layoutMode: layoutMode ?? this.layoutMode,
      useTwoColumnLayout: useTwoColumnLayout ?? this.useTwoColumnLayout,
      sidebarWidthRatio: sidebarWidthRatio ?? this.sidebarWidthRatio,
      sectionOrderPreset: sectionOrderPreset ?? this.sectionOrderPreset,
      sectionOrder:
          resetSectionOrder ? null : sectionOrder ?? this.sectionOrder,
      headerStyle: headerStyle ?? this.headerStyle,
      experienceStyle: experienceStyle ?? this.experienceStyle,
      showDividers: showDividers ?? this.showDividers,
      uppercaseHeaders: uppercaseHeaders ?? this.uppercaseHeaders,
      showProfilePhoto: showProfilePhoto ?? this.showProfilePhoto,
      profilePhotoShape: profilePhotoShape ?? this.profilePhotoShape,
      profilePhotoSize: profilePhotoSize ?? this.profilePhotoSize,
      showContactIcons: showContactIcons ?? this.showContactIcons,
      showSkillLevels: showSkillLevels ?? this.showSkillLevels,
      showProficiencyBars: showProficiencyBars ?? this.showProficiencyBars,
      showSubject: showSubject ?? this.showSubject,
      showRecipient: showRecipient ?? this.showRecipient,
      showGreeting: showGreeting ?? this.showGreeting,
      showClosing: showClosing ?? this.showClosing,
      language: language ?? this.language,
      sectionPageBreaks: sectionPageBreaks ?? this.sectionPageBreaks,
    );
  }
}

// ===========================================================================
// LAYOUT PRESET ENUM (for quick switching in UI)
// ===========================================================================

/// Layout presets for quick switching between configurations
enum LayoutPreset {
  modern(
    'Modern',
    'Bold header with timeline experience',
    Icons.view_agenda,
  ),
  compact(
    'Compact',
    'Dense layout, maximize content',
    Icons.compress,
  ),
  traditional(
    'Traditional',
    'Classic professional style',
    Icons.article,
  ),
  twoColumn(
    'Two-Column',
    'Sidebar layout with visual separation',
    Icons.view_sidebar,
  );

  final String displayName;
  final String description;
  final IconData icon;

  const LayoutPreset(this.displayName, this.description, this.icon);

  /// Convert preset to full TemplateCustomization
  TemplateCustomization toCustomization() {
    switch (this) {
      case LayoutPreset.modern:
        return TemplateCustomization.modern();
      case LayoutPreset.compact:
        return TemplateCustomization.compact();
      case LayoutPreset.traditional:
        return TemplateCustomization.traditional();
      case LayoutPreset.twoColumn:
        return TemplateCustomization.twoColumn();
    }
  }

  /// Apply this preset's design to [current], keeping the settings that belong
  /// to the document rather than to the design.
  TemplateCustomization applyTo(TemplateCustomization current) =>
      toCustomization().copyWith(
        language: current.language,
        sectionOrder: current.sectionOrder,
        sectionPageBreaks: current.sectionPageBreaks,
        uppercaseHeaders: current.uppercaseHeaders,
        showProfilePhoto: current.showProfilePhoto,
        profilePhotoShape: current.profilePhotoShape,
        profilePhotoSize: current.profilePhotoSize,
        showSubject: current.showSubject,
        showRecipient: current.showRecipient,
        showGreeting: current.showGreeting,
        showClosing: current.showClosing,
      );

  /// Locale key for this preset's display name.
  ///
  /// Used when storing [basedOnPresetName] in [PdfPreset] and when
  /// translating the label via `context.tr(localeKey)`.
  /// Falls back gracefully for old stored values that were raw English strings.
  String get localeKey {
    switch (this) {
      case LayoutPreset.modern:
        return 'layout_preset_modern';
      case LayoutPreset.compact:
        return 'layout_preset_compact';
      case LayoutPreset.traditional:
        return 'layout_preset_traditional';
      case LayoutPreset.twoColumn:
        return 'layout_preset_two_column';
    }
  }

  /// Get the preset that best matches a customization
  static LayoutPreset fromCustomization(TemplateCustomization c) {
    if (c.useTwoColumnLayout) return LayoutPreset.twoColumn;
    switch (c.layoutMode) {
      case CvLayoutMode.compact:
        return LayoutPreset.compact;
      case CvLayoutMode.traditional:
        return LayoutPreset.traditional;
      case CvLayoutMode.modern:
      case CvLayoutMode.sidebar:
        return LayoutPreset.modern;
    }
  }
}
