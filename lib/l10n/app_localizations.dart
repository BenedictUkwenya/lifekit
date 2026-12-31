import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_ka.dart';
import 'app_localizations_ru.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('ka'),
    Locale('ru'),
  ];

  /// The application name
  ///
  /// In en, this message translates to:
  /// **'LifeKit'**
  String get appName;

  /// Generic loading state
  ///
  /// In en, this message translates to:
  /// **'Loading…'**
  String get loading;

  /// Generic error message
  ///
  /// In en, this message translates to:
  /// **'Something went wrong. Please try again.'**
  String get errorGeneric;

  /// Retry button label
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get retry;

  /// Cancel button label
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// Save button label
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// Delete button label
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get delete;

  /// Edit button label
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get edit;

  /// Done button label
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get done;

  /// Confirm button label
  ///
  /// In en, this message translates to:
  /// **'Confirm'**
  String get confirm;

  /// Close button label
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get close;

  /// Back button label
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get back;

  /// Next button label
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get next;

  /// Skip button label
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get skip;

  /// Search placeholder / button
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get search;

  /// Empty search results
  ///
  /// In en, this message translates to:
  /// **'No results found.'**
  String get noResults;

  /// See all items link
  ///
  /// In en, this message translates to:
  /// **'See all'**
  String get seeAll;

  /// Submit button label
  ///
  /// In en, this message translates to:
  /// **'Submit'**
  String get submit;

  /// Confirmation yes
  ///
  /// In en, this message translates to:
  /// **'Yes'**
  String get yes;

  /// Confirmation no
  ///
  /// In en, this message translates to:
  /// **'No'**
  String get no;

  /// Divider word
  ///
  /// In en, this message translates to:
  /// **'or'**
  String get or;

  /// Optional field label
  ///
  /// In en, this message translates to:
  /// **'Optional'**
  String get optional;

  /// Sign in button
  ///
  /// In en, this message translates to:
  /// **'Sign In'**
  String get signIn;

  /// Sign out button
  ///
  /// In en, this message translates to:
  /// **'Sign Out'**
  String get signOut;

  /// Sign up link label
  ///
  /// In en, this message translates to:
  /// **'Sign Up'**
  String get signUp;

  /// Create account button
  ///
  /// In en, this message translates to:
  /// **'Create Account'**
  String get createAccount;

  /// Forgot password link
  ///
  /// In en, this message translates to:
  /// **'Forgot Password?'**
  String get forgotPassword;

  /// Email field label
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get emailLabel;

  /// Email field label on signup
  ///
  /// In en, this message translates to:
  /// **'Email Address'**
  String get emailAddressLabel;

  /// Email field placeholder
  ///
  /// In en, this message translates to:
  /// **'Enter your email'**
  String get emailPlaceholder;

  /// Password field label
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get passwordLabel;

  /// Password field placeholder
  ///
  /// In en, this message translates to:
  /// **'Enter your password'**
  String get passwordPlaceholder;

  /// Confirm password field label
  ///
  /// In en, this message translates to:
  /// **'Confirm Password'**
  String get confirmPasswordLabel;

  /// Full name field label
  ///
  /// In en, this message translates to:
  /// **'Full Name'**
  String get fullNameLabel;

  /// Phone number field label
  ///
  /// In en, this message translates to:
  /// **'Phone Number'**
  String get phoneLabel;

  /// Login screen title
  ///
  /// In en, this message translates to:
  /// **'Welcome Back'**
  String get loginTitle;

  /// Login screen subtitle
  ///
  /// In en, this message translates to:
  /// **'Sign in to continue'**
  String get loginSubtitle;

  /// Login submit button
  ///
  /// In en, this message translates to:
  /// **'Sign In'**
  String get loginButton;

  /// Prompt to sign up on login screen
  ///
  /// In en, this message translates to:
  /// **'Don\'t have an account?'**
  String get noAccountPrompt;

  /// Register screen title
  ///
  /// In en, this message translates to:
  /// **'Create Your Account'**
  String get registerTitle;

  /// Register screen subtitle
  ///
  /// In en, this message translates to:
  /// **'Complete the info below to create your account'**
  String get registerSubtitle;

  /// Register submit button
  ///
  /// In en, this message translates to:
  /// **'Create Account'**
  String get registerButton;

  /// Prompt to sign in on register screen
  ///
  /// In en, this message translates to:
  /// **'Already have an account?'**
  String get haveAccountPrompt;

  /// Continue to next signup step
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get continueButton;

  /// Complete signup button
  ///
  /// In en, this message translates to:
  /// **'Finish'**
  String get finish;

  /// Email required validation error
  ///
  /// In en, this message translates to:
  /// **'Please enter your email address.'**
  String get errorEmailRequired;

  /// Email invalid validation error
  ///
  /// In en, this message translates to:
  /// **'Please enter a valid email address.'**
  String get errorEmailInvalid;

  /// Password required validation error
  ///
  /// In en, this message translates to:
  /// **'Please enter a password.'**
  String get errorPasswordRequired;

  /// Password too short validation error
  ///
  /// In en, this message translates to:
  /// **'Password must be at least 6 characters.'**
  String get errorPasswordShort;

  /// Passwords don't match validation error
  ///
  /// In en, this message translates to:
  /// **'Passwords don\'t match. Please try again.'**
  String get errorPasswordMatch;

  /// Name required validation error
  ///
  /// In en, this message translates to:
  /// **'Please enter your full name.'**
  String get errorNameRequired;

  /// Login header carousel slide title
  ///
  /// In en, this message translates to:
  /// **'Welcome Back!'**
  String get loginSlideWelcomeBackTitle;

  /// Login header carousel slide subtitle
  ///
  /// In en, this message translates to:
  /// **'Great to see you again 👋'**
  String get loginSlideWelcomeBackSubtitle;

  /// Success toast after login
  ///
  /// In en, this message translates to:
  /// **'Welcome back! 👋'**
  String get welcomeBackToast;

  /// OAuth sign-in error toast
  ///
  /// In en, this message translates to:
  /// **'Sign-in failed. Please try again.'**
  String get signInFailed;

  /// OTP verification step title
  ///
  /// In en, this message translates to:
  /// **'Verify your email'**
  String get verifyYourEmail;

  /// Resend OTP link
  ///
  /// In en, this message translates to:
  /// **'Didn\'t get a code? Resend'**
  String get didntGetCodeResend;

  /// Profile photo step title
  ///
  /// In en, this message translates to:
  /// **'Almost done!'**
  String get almostDone;

  /// Profile photo step subtitle
  ///
  /// In en, this message translates to:
  /// **'Add a profile picture — you can always skip this'**
  String get addProfilePictureOptional;

  /// Signup success toast
  ///
  /// In en, this message translates to:
  /// **'Welcome to LifeKit! 🎉'**
  String get welcomeToLifeKit;

  /// Signup completion success toast
  ///
  /// In en, this message translates to:
  /// **'You\'re all set! Welcome to LifeKit 🎉'**
  String get allSetWelcome;

  /// Signup step 1 screen title
  ///
  /// In en, this message translates to:
  /// **'Hi, Welcome to LifeKit'**
  String get signupWelcomeTitle;

  /// Signup password step title
  ///
  /// In en, this message translates to:
  /// **'Choose a password'**
  String get choosePasswordTitle;

  /// Signup password step subtitle
  ///
  /// In en, this message translates to:
  /// **'Pick something secure — at least 6 characters'**
  String get choosePasswordSubtitle;

  /// Splash screen tagline
  ///
  /// In en, this message translates to:
  /// **'...Explore Diversity, Create New Bonds'**
  String get splashTagline;

  /// Onboarding slide 1 title
  ///
  /// In en, this message translates to:
  /// **'Offer Your Skills.\nEarn on Your Terms'**
  String get onboardingOfferSkillsTitle;

  /// Onboarding slide 1 description
  ///
  /// In en, this message translates to:
  /// **'Turn your talent into income by offering your services to a vibrant community that values what you do.'**
  String get onboardingOfferSkillsDesc;

  /// Onboarding slide 2 title
  ///
  /// In en, this message translates to:
  /// **'Book Trusted\nServices Anytime,\nAnywhere'**
  String get onboardingBookServicesTitle;

  /// Onboarding slide 2 description
  ///
  /// In en, this message translates to:
  /// **'Get access to reliable services near you, from beauty to home repairs, wellness, personal care, and more - all in one app.'**
  String get onboardingBookServicesDesc;

  /// Onboarding slide 3 title
  ///
  /// In en, this message translates to:
  /// **'Where Community\nMeets Opportunity'**
  String get onboardingCommunityTitle;

  /// Onboarding slide 3 description
  ///
  /// In en, this message translates to:
  /// **'Connect, share, and grow with people who get you.'**
  String get onboardingCommunityDesc;

  /// Get started button on onboarding
  ///
  /// In en, this message translates to:
  /// **'Get Started'**
  String get getStarted;

  /// Forgot password screen title
  ///
  /// In en, this message translates to:
  /// **'Reset your\npassword'**
  String get resetYourPassword;

  /// Forgot password instructions
  ///
  /// In en, this message translates to:
  /// **'Enter the email associated with your account. We\'ll send you a link to reset your password.'**
  String get resetPasswordInstructions;

  /// Forgot password submit button
  ///
  /// In en, this message translates to:
  /// **'Send Reset Link'**
  String get sendResetLink;

  /// Forgot password success title
  ///
  /// In en, this message translates to:
  /// **'Check your email'**
  String get checkYourEmail;

  /// Forgot password spam hint
  ///
  /// In en, this message translates to:
  /// **'Didn\'t receive it? Check your spam folder.'**
  String get checkSpamFolder;

  /// Return to login from forgot password
  ///
  /// In en, this message translates to:
  /// **'Back to Login'**
  String get backToLogin;

  /// Reset password screen title
  ///
  /// In en, this message translates to:
  /// **'Set a new password'**
  String get setNewPasswordTitle;

  /// Reset password screen subtitle
  ///
  /// In en, this message translates to:
  /// **'Choose a strong password for your account.'**
  String get setNewPasswordSubtitle;

  /// Reset password submit button
  ///
  /// In en, this message translates to:
  /// **'Update Password'**
  String get updatePasswordButton;

  /// Reset password success title
  ///
  /// In en, this message translates to:
  /// **'Password updated'**
  String get passwordUpdatedTitle;

  /// Reset password success message
  ///
  /// In en, this message translates to:
  /// **'Your password has been changed. You can sign in with your new password.'**
  String get passwordUpdatedMessage;

  /// Invalid reset link title
  ///
  /// In en, this message translates to:
  /// **'Link expired'**
  String get resetLinkInvalidTitle;

  /// Invalid reset link message
  ///
  /// In en, this message translates to:
  /// **'This password reset link is invalid or has expired. Request a new one.'**
  String get resetLinkInvalidMessage;

  /// Forgot password success body with email
  ///
  /// In en, this message translates to:
  /// **'We sent a password reset link to\n{email}'**
  String emailSentTo(String email);

  /// Retry forgot password with another email
  ///
  /// In en, this message translates to:
  /// **'Try a different email'**
  String get tryDifferentEmail;

  /// AI onboarding screen title
  ///
  /// In en, this message translates to:
  /// **'AI Setup Guide'**
  String get aiSetupGuide;

  /// AI onboarding loading message
  ///
  /// In en, this message translates to:
  /// **'AI is analyzing your profile…'**
  String get aiAnalyzingProfile;

  /// AI onboarding field label
  ///
  /// In en, this message translates to:
  /// **'Your Goals'**
  String get yourGoals;

  /// AI onboarding goals placeholder
  ///
  /// In en, this message translates to:
  /// **'e.g. Earn extra income, find reliable service providers'**
  String get yourGoalsHint;

  /// AI onboarding field label
  ///
  /// In en, this message translates to:
  /// **'Your Skills'**
  String get yourSkills;

  /// AI onboarding skills placeholder
  ///
  /// In en, this message translates to:
  /// **'e.g. Cooking, plumbing, teaching, graphic design'**
  String get yourSkillsHint;

  /// AI onboarding field label
  ///
  /// In en, this message translates to:
  /// **'Your Interests'**
  String get yourInterests;

  /// AI onboarding interests placeholder
  ///
  /// In en, this message translates to:
  /// **'e.g. Music, food, fitness, technology'**
  String get yourInterestsHint;

  /// AI onboarding CTA button
  ///
  /// In en, this message translates to:
  /// **'Generate My 7-Day Plan'**
  String get generateMySevenDayPlan;

  /// AI onboarding completion button
  ///
  /// In en, this message translates to:
  /// **'Finish & Go to Home'**
  String get finishAndGoToHome;

  /// AI plan day card action button
  ///
  /// In en, this message translates to:
  /// **'Take Action'**
  String get takeAction;

  /// AI plan generation error
  ///
  /// In en, this message translates to:
  /// **'Failed to generate plan. Please try again.'**
  String get failedToGeneratePlan;

  /// Bottom navigation label
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get navHome;

  /// Bottom navigation label
  ///
  /// In en, this message translates to:
  /// **'Explore'**
  String get navExplore;

  /// Bottom navigation label
  ///
  /// In en, this message translates to:
  /// **'Feeds'**
  String get navFeeds;

  /// Bottom navigation label
  ///
  /// In en, this message translates to:
  /// **'Chats'**
  String get navChats;

  /// Bottom navigation label
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get navProfile;

  /// Home tab label
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get homeTabDiscover;

  /// Feed tab label
  ///
  /// In en, this message translates to:
  /// **'Feeds'**
  String get homeTabFeed;

  /// Bookings tab label
  ///
  /// In en, this message translates to:
  /// **'Bookings'**
  String get homeTabBookings;

  /// Groups tab label
  ///
  /// In en, this message translates to:
  /// **'Groups'**
  String get homeTabGroups;

  /// Profile tab label
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get homeTabProfile;

  /// AI recommended section header
  ///
  /// In en, this message translates to:
  /// **'Recommended for You'**
  String get homeAIRecommended;

  /// Trending section header
  ///
  /// In en, this message translates to:
  /// **'Trending'**
  String get homeTrending;

  /// Near you section header
  ///
  /// In en, this message translates to:
  /// **'Near You'**
  String get homeNearYou;

  /// Home search hint
  ///
  /// In en, this message translates to:
  /// **'Search services'**
  String get searchServicesProviders;

  /// Quick action and settings label
  ///
  /// In en, this message translates to:
  /// **'My Bookings'**
  String get myBookings;

  /// Quick action label
  ///
  /// In en, this message translates to:
  /// **'Rewards'**
  String get rewards;

  /// Explore section CTA
  ///
  /// In en, this message translates to:
  /// **'Explore'**
  String get explore;

  /// Popular badge and tab label
  ///
  /// In en, this message translates to:
  /// **'Popular'**
  String get popular;

  /// Home and groups screen title
  ///
  /// In en, this message translates to:
  /// **'Communities'**
  String get communities;

  /// Communities section tagline
  ///
  /// In en, this message translates to:
  /// **'Find your tribe, share your world'**
  String get findYourTribe;

  /// Home section header
  ///
  /// In en, this message translates to:
  /// **'Popular Providers'**
  String get popularProviders;

  /// Recent searches section header
  ///
  /// In en, this message translates to:
  /// **'Recent searches'**
  String get recentSearches;

  /// Dismiss dialog button
  ///
  /// In en, this message translates to:
  /// **'Maybe later'**
  String get maybeLater;

  /// Bookings screen app bar title
  ///
  /// In en, this message translates to:
  /// **'Bookings'**
  String get bookingTitle;

  /// Upcoming bookings tab
  ///
  /// In en, this message translates to:
  /// **'Upcoming'**
  String get bookingUpcoming;

  /// Past bookings tab
  ///
  /// In en, this message translates to:
  /// **'Past'**
  String get bookingPast;

  /// Pending bookings tab
  ///
  /// In en, this message translates to:
  /// **'Pending'**
  String get bookingPending;

  /// Bookings tab label
  ///
  /// In en, this message translates to:
  /// **'Client Requests'**
  String get clientRequests;

  /// Bookings tab label
  ///
  /// In en, this message translates to:
  /// **'My Swaps'**
  String get mySwaps;

  /// Booking status: pending
  ///
  /// In en, this message translates to:
  /// **'Pending'**
  String get bookingStatusPending;

  /// Booking status: confirmed
  ///
  /// In en, this message translates to:
  /// **'Confirmed'**
  String get bookingStatusConfirmed;

  /// Booking status: completed
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get bookingStatusCompleted;

  /// Booking status: cancelled
  ///
  /// In en, this message translates to:
  /// **'Cancelled'**
  String get bookingStatusCancelled;

  /// No description provided for @bookingStatusRequested.
  ///
  /// In en, this message translates to:
  /// **'Requested'**
  String get bookingStatusRequested;

  /// No description provided for @bookingStatusBooked.
  ///
  /// In en, this message translates to:
  /// **'Booked'**
  String get bookingStatusBooked;

  /// No description provided for @bookingStatusAwaitingConfirmation.
  ///
  /// In en, this message translates to:
  /// **'Awaiting confirmation'**
  String get bookingStatusAwaitingConfirmation;

  /// No description provided for @bookingStatusLateCancelled.
  ///
  /// In en, this message translates to:
  /// **'Late cancelled'**
  String get bookingStatusLateCancelled;

  /// No description provided for @bookingStatusDisputed.
  ///
  /// In en, this message translates to:
  /// **'Disputed'**
  String get bookingStatusDisputed;

  /// No description provided for @bookingStatusRefunded.
  ///
  /// In en, this message translates to:
  /// **'Refunded'**
  String get bookingStatusRefunded;

  /// No description provided for @bookingStatusPaidOut.
  ///
  /// In en, this message translates to:
  /// **'Paid out'**
  String get bookingStatusPaidOut;

  /// Cancel booking button
  ///
  /// In en, this message translates to:
  /// **'Cancel Booking'**
  String get bookingCancelButton;

  /// Confirm booking cancellation dialog
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to cancel this booking?'**
  String get bookingConfirmCancel;

  /// Empty upcoming bookings state
  ///
  /// In en, this message translates to:
  /// **'No service booked yet.'**
  String get bookingNoUpcoming;

  /// Empty past bookings state
  ///
  /// In en, this message translates to:
  /// **'No requests received yet.'**
  String get bookingNoPast;

  /// Booking filter chip
  ///
  /// In en, this message translates to:
  /// **'Ongoing'**
  String get filterOngoing;

  /// Booking filter chip
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get filterCompleted;

  /// Booking filter chip
  ///
  /// In en, this message translates to:
  /// **'Upcoming'**
  String get filterUpcoming;

  /// Provider accept booking snackbar
  ///
  /// In en, this message translates to:
  /// **'Request Accepted! Client notified.'**
  String get requestAccepted;

  /// Provider reject booking snackbar
  ///
  /// In en, this message translates to:
  /// **'Request Rejected.'**
  String get requestRejected;

  /// Reject booking request button
  ///
  /// In en, this message translates to:
  /// **'Reject'**
  String get reject;

  /// Accept booking request button
  ///
  /// In en, this message translates to:
  /// **'Accept'**
  String get accept;

  /// Open booking tracking button
  ///
  /// In en, this message translates to:
  /// **'Track Status'**
  String get trackStatus;

  /// Urgent booking time badge
  ///
  /// In en, this message translates to:
  /// **'🔴 Happening Now!'**
  String get happeningNow;

  /// Relative time next day
  ///
  /// In en, this message translates to:
  /// **'tomorrow'**
  String get tomorrow;

  /// Booking status label
  ///
  /// In en, this message translates to:
  /// **'Waiting Approval'**
  String get waitingApproval;

  /// Skill Swap FAB label
  ///
  /// In en, this message translates to:
  /// **'Skill Swap'**
  String get skillSwap;

  /// Swaps empty state title
  ///
  /// In en, this message translates to:
  /// **'No Swaps Yet'**
  String get noSwapsYet;

  /// Swaps empty state body
  ///
  /// In en, this message translates to:
  /// **'Exchange skills with others.\nBrowse the Swap Board to find your first match.'**
  String get noSwapsYetDescription;

  /// Swaps empty state CTA
  ///
  /// In en, this message translates to:
  /// **'Browse Swap Board'**
  String get browseSwapBoard;

  /// Confirmed swap status
  ///
  /// In en, this message translates to:
  /// **'Swap Active'**
  String get swapActive;

  /// No description provided for @swapTheirOffer.
  ///
  /// In en, this message translates to:
  /// **'Their offer'**
  String get swapTheirOffer;

  /// No description provided for @swapWants.
  ///
  /// In en, this message translates to:
  /// **'Wants'**
  String get swapWants;

  /// No description provided for @swapYouOffered.
  ///
  /// In en, this message translates to:
  /// **'You offered'**
  String get swapYouOffered;

  /// No description provided for @swapWanted.
  ///
  /// In en, this message translates to:
  /// **'Wanted'**
  String get swapWanted;

  /// No description provided for @swapWantsToSwapWithYou.
  ///
  /// In en, this message translates to:
  /// **'wants to swap with you'**
  String get swapWantsToSwapWithYou;

  /// No description provided for @swapViewBooking.
  ///
  /// In en, this message translates to:
  /// **'View booking'**
  String get swapViewBooking;

  /// No description provided for @swapStatusAccepted.
  ///
  /// In en, this message translates to:
  /// **'✓ Accepted'**
  String get swapStatusAccepted;

  /// No description provided for @swapStatusDeclined.
  ///
  /// In en, this message translates to:
  /// **'✗ Declined'**
  String get swapStatusDeclined;

  /// No description provided for @swapStatusCancelled.
  ///
  /// In en, this message translates to:
  /// **'Cancelled'**
  String get swapStatusCancelled;

  /// No description provided for @swapStatusPending.
  ///
  /// In en, this message translates to:
  /// **'⏳ Pending'**
  String get swapStatusPending;

  /// No description provided for @swapStatusCompleted.
  ///
  /// In en, this message translates to:
  /// **'✓ Completed'**
  String get swapStatusCompleted;

  /// No description provided for @swapLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load swaps. Pull down to try again.'**
  String get swapLoadFailed;

  /// Complete swap/task button
  ///
  /// In en, this message translates to:
  /// **'Mark Done'**
  String get markDone;

  /// Services screen title
  ///
  /// In en, this message translates to:
  /// **'Services'**
  String get servicesTitle;

  /// Price label on service card
  ///
  /// In en, this message translates to:
  /// **'Price'**
  String get servicePrice;

  /// Hourly rate suffix
  ///
  /// In en, this message translates to:
  /// **'/ hr'**
  String get serviceHourlyRate;

  /// Add to cart button
  ///
  /// In en, this message translates to:
  /// **'Add to Cart'**
  String get serviceAddToCart;

  /// Book now button
  ///
  /// In en, this message translates to:
  /// **'Book Now'**
  String get serviceBookNow;

  /// About section on service detail
  ///
  /// In en, this message translates to:
  /// **'About This Service'**
  String get serviceAbout;

  /// Provider section label
  ///
  /// In en, this message translates to:
  /// **'Provider'**
  String get serviceProvider;

  /// Reviews section label
  ///
  /// In en, this message translates to:
  /// **'Reviews'**
  String get serviceReviews;

  /// Explore empty state title
  ///
  /// In en, this message translates to:
  /// **'No services found'**
  String get noServicesFound;

  /// Explore empty state subtitle
  ///
  /// In en, this message translates to:
  /// **'New services will appear here once available.'**
  String get noServicesFoundSubtitle;

  /// Create service button
  ///
  /// In en, this message translates to:
  /// **'Create Service'**
  String get createService;

  /// Dashboard quick action
  ///
  /// In en, this message translates to:
  /// **'Add\nService'**
  String get addService;

  /// Dashboard quick action
  ///
  /// In en, this message translates to:
  /// **'My\nServices'**
  String get myServices;

  /// Cart screen title
  ///
  /// In en, this message translates to:
  /// **'My Cart'**
  String get cartTitle;

  /// Empty cart message
  ///
  /// In en, this message translates to:
  /// **'Your cart is empty.'**
  String get cartEmpty;

  /// Cart total label
  ///
  /// In en, this message translates to:
  /// **'Total'**
  String get cartTotal;

  /// Checkout button
  ///
  /// In en, this message translates to:
  /// **'Confirm Booking'**
  String get cartCheckout;

  /// Remove item from cart
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get cartRemoveItem;

  /// Payment screen title
  ///
  /// In en, this message translates to:
  /// **'Payment'**
  String get paymentTitle;

  /// Confirm payment button
  ///
  /// In en, this message translates to:
  /// **'Confirm Payment'**
  String get paymentConfirm;

  /// Payment success message
  ///
  /// In en, this message translates to:
  /// **'Booking Confirmed!'**
  String get paymentSuccess;

  /// Payment failed message
  ///
  /// In en, this message translates to:
  /// **'Payment failed. Please try again.'**
  String get paymentFailed;

  /// Stripe cancel snackbar
  ///
  /// In en, this message translates to:
  /// **'Payment Cancelled'**
  String get paymentCancelled;

  /// Profile screen title
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get profileTitle;

  /// Edit profile button
  ///
  /// In en, this message translates to:
  /// **'Edit Profile'**
  String get profileEdit;

  /// Bookings menu item in profile
  ///
  /// In en, this message translates to:
  /// **'My Bookings'**
  String get profileBookings;

  /// Logout button in profile
  ///
  /// In en, this message translates to:
  /// **'Log Out'**
  String get profileLogout;

  /// Logout confirmation dialog
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to log out?'**
  String get profileLogoutConfirm;

  /// Reviews section on profile
  ///
  /// In en, this message translates to:
  /// **'Reviews'**
  String get profileReviews;

  /// Followers count label
  ///
  /// In en, this message translates to:
  /// **'Followers'**
  String get profileFollowers;

  /// Following count label
  ///
  /// In en, this message translates to:
  /// **'Following'**
  String get profileFollowing;

  /// Follow button
  ///
  /// In en, this message translates to:
  /// **'Follow'**
  String get profileFollow;

  /// Unfollow button
  ///
  /// In en, this message translates to:
  /// **'Unfollow'**
  String get profileUnfollow;

  /// Profile load error
  ///
  /// In en, this message translates to:
  /// **'Failed to load profile'**
  String get failedToLoadProfile;

  /// Empty profile bio
  ///
  /// In en, this message translates to:
  /// **'No bio added'**
  String get noBioAdded;

  /// Profile wallet card label
  ///
  /// In en, this message translates to:
  /// **'Wallet Balance'**
  String get walletBalance;

  /// Trial banner title
  ///
  /// In en, this message translates to:
  /// **'Launch Offer: Pro Trial Active'**
  String get launchOfferProTrial;

  /// Subscription usage section
  ///
  /// In en, this message translates to:
  /// **'Account Usage'**
  String get accountUsage;

  /// Open subscription plans button
  ///
  /// In en, this message translates to:
  /// **'Upgrade Plan'**
  String get upgradePlan;

  /// Founding member badge
  ///
  /// In en, this message translates to:
  /// **'🌟 Founding Member'**
  String get foundingMember;

  /// Profile business tools section
  ///
  /// In en, this message translates to:
  /// **'Business Tools'**
  String get businessTools;

  /// Business tool and settings label
  ///
  /// In en, this message translates to:
  /// **'Edit Profile'**
  String get editProfile;

  /// Settings section header
  ///
  /// In en, this message translates to:
  /// **'General Settings'**
  String get generalSettings;

  /// Settings item
  ///
  /// In en, this message translates to:
  /// **'Personal Information'**
  String get personalInformation;

  /// Settings screen title
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settingsTitle;

  /// Language setting item
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get settingsLanguage;

  /// Notifications setting item
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get settingsNotifications;

  /// Security setting item
  ///
  /// In en, this message translates to:
  /// **'Password & Security'**
  String get settingsSecurity;

  /// Help & support setting item
  ///
  /// In en, this message translates to:
  /// **'Help Center'**
  String get settingsHelp;

  /// About setting item
  ///
  /// In en, this message translates to:
  /// **'About LifeKit'**
  String get settingsAbout;

  /// Delete account setting item
  ///
  /// In en, this message translates to:
  /// **'Delete Account'**
  String get settingsDeleteAccount;

  /// Settings item
  ///
  /// In en, this message translates to:
  /// **'Help Center'**
  String get helpCenter;

  /// Support section header
  ///
  /// In en, this message translates to:
  /// **'Support'**
  String get support;

  /// Logout settings item
  ///
  /// In en, this message translates to:
  /// **'Log Out'**
  String get logOut;

  /// Wallet screen title
  ///
  /// In en, this message translates to:
  /// **'Wallet'**
  String get walletTitle;

  /// Top up wallet button
  ///
  /// In en, this message translates to:
  /// **'Top Up'**
  String get walletTopUp;

  /// Withdraw from wallet button
  ///
  /// In en, this message translates to:
  /// **'Withdraw'**
  String get walletWithdraw;

  /// Transaction history section
  ///
  /// In en, this message translates to:
  /// **'Transaction History'**
  String get walletTransactions;

  /// Empty wallet transactions state
  ///
  /// In en, this message translates to:
  /// **'No transactions yet.'**
  String get walletNoTransactions;

  /// Wallet settings snackbar
  ///
  /// In en, this message translates to:
  /// **'Wallet settings are coming soon!'**
  String get walletSettingsComingSoon;

  /// Withdraw dialog title
  ///
  /// In en, this message translates to:
  /// **'Withdraw'**
  String get withdraw;

  /// Amount input hint
  ///
  /// In en, this message translates to:
  /// **'Enter amount'**
  String get enterAmount;

  /// Withdraw validation
  ///
  /// In en, this message translates to:
  /// **'Enter a valid amount.'**
  String get enterValidAmount;

  /// Withdraw validation
  ///
  /// In en, this message translates to:
  /// **'Amount exceeds balance.'**
  String get amountExceedsBalance;

  /// Withdraw success snackbar
  ///
  /// In en, this message translates to:
  /// **'Withdrawal completed.'**
  String get withdrawalCompleted;

  /// Wallet stats label
  ///
  /// In en, this message translates to:
  /// **'Weekly Income'**
  String get weeklyIncome;

  /// Wallet points label
  ///
  /// In en, this message translates to:
  /// **'Points'**
  String get points;

  /// Wallet action button
  ///
  /// In en, this message translates to:
  /// **'Add Money'**
  String get addMoney;

  /// Stripe connect CTA
  ///
  /// In en, this message translates to:
  /// **'Setup Payouts'**
  String get setupPayouts;

  /// Wallet QR scan button
  ///
  /// In en, this message translates to:
  /// **'Scan'**
  String get scan;

  /// QR scan snackbar
  ///
  /// In en, this message translates to:
  /// **'QR scan payments are coming soon!'**
  String get qrScanComingSoon;

  /// Add money screen title
  ///
  /// In en, this message translates to:
  /// **'Fund Wallet'**
  String get fundWallet;

  /// Deposit minimum validation
  ///
  /// In en, this message translates to:
  /// **'Minimum deposit is \$5'**
  String get minimumDepositFive;

  /// Deposit success snackbar
  ///
  /// In en, this message translates to:
  /// **'Wallet funded successfully!'**
  String get walletFundedSuccessfully;

  /// Add money helper text
  ///
  /// In en, this message translates to:
  /// **'Minimum deposit: \$5.00'**
  String get minimumDepositAmount;

  /// Stripe payment button
  ///
  /// In en, this message translates to:
  /// **'Pay with Card'**
  String get payWithCard;

  /// Payment security badge
  ///
  /// In en, this message translates to:
  /// **'Secured by Stripe'**
  String get securedByStripe;

  /// Groups screen title
  ///
  /// In en, this message translates to:
  /// **'Communities'**
  String get groupsTitle;

  /// Join group button
  ///
  /// In en, this message translates to:
  /// **'Join'**
  String get groupsJoin;

  /// Leave group button
  ///
  /// In en, this message translates to:
  /// **'Leave'**
  String get groupsLeave;

  /// Members count label
  ///
  /// In en, this message translates to:
  /// **'Members'**
  String get groupsMembers;

  /// Create group button
  ///
  /// In en, this message translates to:
  /// **'Create'**
  String get groupsCreateGroup;

  /// Empty groups state
  ///
  /// In en, this message translates to:
  /// **'No groups found.'**
  String get groupsNoGroups;

  /// Communities screen subtitle
  ///
  /// In en, this message translates to:
  /// **'Find your people, share your world'**
  String get findYourPeople;

  /// Feed screen title
  ///
  /// In en, this message translates to:
  /// **'Feeds'**
  String get feedTitle;

  /// Feed new post placeholder
  ///
  /// In en, this message translates to:
  /// **'Share something…'**
  String get feedNewPost;

  /// Like post button
  ///
  /// In en, this message translates to:
  /// **'Like'**
  String get feedLike;

  /// Comment on post button
  ///
  /// In en, this message translates to:
  /// **'Comment'**
  String get feedComment;

  /// Share post button
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get feedShare;

  /// Empty feed state
  ///
  /// In en, this message translates to:
  /// **'No posts yet. Be the first to share!'**
  String get feedNoPost;

  /// Places screen title
  ///
  /// In en, this message translates to:
  /// **'Places'**
  String get placesTitle;

  /// Places search field hint
  ///
  /// In en, this message translates to:
  /// **'Search restaurants, cafés, hotels...'**
  String get searchPlacesHint;

  /// Empty places state
  ///
  /// In en, this message translates to:
  /// **'No places nearby'**
  String get noPlacesNearby;

  /// Places loading status
  ///
  /// In en, this message translates to:
  /// **'Locating you...'**
  String get locatingYou;

  /// Places fetch status
  ///
  /// In en, this message translates to:
  /// **'Finding places near you...'**
  String get findingPlacesNearYou;

  /// Places category filter
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get categoryAll;

  /// Places category filter
  ///
  /// In en, this message translates to:
  /// **'Restaurant'**
  String get categoryRestaurant;

  /// Places category filter
  ///
  /// In en, this message translates to:
  /// **'Café'**
  String get categoryCafe;

  /// Places category filter
  ///
  /// In en, this message translates to:
  /// **'Hotel'**
  String get categoryHotel;

  /// Notifications screen title
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get notificationsTitle;

  /// Empty notifications state
  ///
  /// In en, this message translates to:
  /// **'No notifications yet.'**
  String get notificationsEmpty;

  /// Mark all notifications as read
  ///
  /// In en, this message translates to:
  /// **'Mark all as read'**
  String get notificationsMarkAllRead;

  /// Language settings screen title
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get languageTitle;

  /// English language option
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get languageEnglish;

  /// Georgian language option
  ///
  /// In en, this message translates to:
  /// **'Georgian'**
  String get languageGeorgian;

  /// Russian language option
  ///
  /// In en, this message translates to:
  /// **'Russian'**
  String get languageRussian;

  /// Georgian language native name
  ///
  /// In en, this message translates to:
  /// **'ქართული'**
  String get languageNativeGeorgian;

  /// Russian language native name
  ///
  /// In en, this message translates to:
  /// **'Русский'**
  String get languageNativeRussian;

  /// Free subscription plan
  ///
  /// In en, this message translates to:
  /// **'Free'**
  String get subscriptionPlanFree;

  /// Pro subscription plan
  ///
  /// In en, this message translates to:
  /// **'Pro'**
  String get subscriptionPlanPro;

  /// Business subscription plan
  ///
  /// In en, this message translates to:
  /// **'Business'**
  String get subscriptionPlanBusiness;

  /// Upgrade plan button
  ///
  /// In en, this message translates to:
  /// **'Upgrade'**
  String get subscriptionUpgrade;

  /// Chat screen title
  ///
  /// In en, this message translates to:
  /// **'Messages'**
  String get chatTitle;

  /// Chat input placeholder
  ///
  /// In en, this message translates to:
  /// **'Type a message…'**
  String get chatInputPlaceholder;

  /// Chat send button
  ///
  /// In en, this message translates to:
  /// **'Send'**
  String get chatSend;

  /// Empty chat state
  ///
  /// In en, this message translates to:
  /// **'No messages yet. Start the conversation!'**
  String get chatNoMessages;

  /// Provider dashboard title
  ///
  /// In en, this message translates to:
  /// **'Dashboard'**
  String get providerDashboard;

  /// Dashboard section label
  ///
  /// In en, this message translates to:
  /// **'Quick Actions'**
  String get quickActions;

  /// Dashboard earnings label
  ///
  /// In en, this message translates to:
  /// **'Total Earnings'**
  String get totalEarnings;

  /// Dashboard period label
  ///
  /// In en, this message translates to:
  /// **'This Week'**
  String get thisWeek;

  /// Dashboard stat label
  ///
  /// In en, this message translates to:
  /// **'Jobs Done'**
  String get jobsDone;

  /// Dashboard stat label
  ///
  /// In en, this message translates to:
  /// **'Avg Rating'**
  String get avgRating;

  /// Dashboard AI section title
  ///
  /// In en, this message translates to:
  /// **'AI Opportunity Radar'**
  String get aiOpportunityRadar;

  /// AI opportunities subtitle
  ///
  /// In en, this message translates to:
  /// **'Services you could offer right now'**
  String get servicesYouCouldOffer;

  /// AI opportunities empty
  ///
  /// In en, this message translates to:
  /// **'No opportunities found right now.'**
  String get noOpportunitiesFound;

  /// AI opportunity CTA
  ///
  /// In en, this message translates to:
  /// **'Create Service'**
  String get createServiceButton;

  /// Reviews screen title
  ///
  /// In en, this message translates to:
  /// **'Reviews'**
  String get reviewsTitle;

  /// Write review button
  ///
  /// In en, this message translates to:
  /// **'Write a Review'**
  String get reviewsWriteReview;

  /// Empty reviews state
  ///
  /// In en, this message translates to:
  /// **'No reviews yet.'**
  String get reviewsNoReviews;

  /// Review text placeholder
  ///
  /// In en, this message translates to:
  /// **'Write a comment (optional)...'**
  String get reviewsRatePlaceholder;

  /// Submit review button
  ///
  /// In en, this message translates to:
  /// **'Submit Review'**
  String get reviewsSubmit;

  /// Leave review success snackbar
  ///
  /// In en, this message translates to:
  /// **'Review Submitted!'**
  String get reviewSubmitted;

  /// Reviewer name fallback
  ///
  /// In en, this message translates to:
  /// **'Anonymous'**
  String get anonymous;

  /// Skill swap screen title
  ///
  /// In en, this message translates to:
  /// **'Skill Swap'**
  String get skillSwapTitle;

  /// Discover swaps tab
  ///
  /// In en, this message translates to:
  /// **'Discover Swaps'**
  String get skillSwapDiscover;

  /// Propose swap button
  ///
  /// In en, this message translates to:
  /// **'Propose a Swap'**
  String get skillSwapPropose;

  /// Accept swap button
  ///
  /// In en, this message translates to:
  /// **'Accept'**
  String get skillSwapAccept;

  /// Decline swap button
  ///
  /// In en, this message translates to:
  /// **'Decline'**
  String get skillSwapDecline;

  /// Empty skill swap state
  ///
  /// In en, this message translates to:
  /// **'No swap offers available.'**
  String get skillSwapNoSwaps;

  /// AI assistant screen title
  ///
  /// In en, this message translates to:
  /// **'AI Assistant'**
  String get aiAssistantTitle;

  /// AI assistant input placeholder
  ///
  /// In en, this message translates to:
  /// **'Ask me anything about LifeKit…'**
  String get aiAssistantPlaceholder;

  /// AI assistant send button
  ///
  /// In en, this message translates to:
  /// **'Send'**
  String get aiAssistantSend;

  /// Fallback provider name
  ///
  /// In en, this message translates to:
  /// **'Provider'**
  String get providerFallback;

  /// Fallback display name
  ///
  /// In en, this message translates to:
  /// **'User'**
  String get userFallback;

  /// Fallback unknown entity
  ///
  /// In en, this message translates to:
  /// **'Unknown'**
  String get unknown;

  /// Fallback untitled service
  ///
  /// In en, this message translates to:
  /// **'Untitled'**
  String get untitled;

  /// Status label
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get completed;

  /// Status label
  ///
  /// In en, this message translates to:
  /// **'Cancelled'**
  String get cancelled;

  /// Status label
  ///
  /// In en, this message translates to:
  /// **'Pending'**
  String get pending;

  /// Status label
  ///
  /// In en, this message translates to:
  /// **'Confirmed'**
  String get confirmed;

  /// Transaction status label
  ///
  /// In en, this message translates to:
  /// **'Success'**
  String get success;

  /// Chart empty state
  ///
  /// In en, this message translates to:
  /// **'No data yet'**
  String get noDataYet;

  /// Refresh button tooltip
  ///
  /// In en, this message translates to:
  /// **'Refresh'**
  String get refresh;

  /// Login slider slide 2 title
  ///
  /// In en, this message translates to:
  /// **'Your Progress Awaits'**
  String get loginSlideProgressTitle;

  /// Login slider slide 2 subtitle
  ///
  /// In en, this message translates to:
  /// **'Keep the momentum going'**
  String get loginSlideProgressSubtitle;

  /// Login slider slide 3 title
  ///
  /// In en, this message translates to:
  /// **'AI Insights Ready'**
  String get loginSlideAITitle;

  /// Login slider slide 3 subtitle
  ///
  /// In en, this message translates to:
  /// **'Fresh personalized recommendations'**
  String get loginSlideAISubtitle;

  /// Login slider slide 4 title
  ///
  /// In en, this message translates to:
  /// **'Your Community'**
  String get loginSlideCommunityTitle;

  /// Login slider slide 4 subtitle
  ///
  /// In en, this message translates to:
  /// **'See what\'s happening in your circle'**
  String get loginSlideCommunitySubtitle;

  /// Signup slider slide 1 subtitle
  ///
  /// In en, this message translates to:
  /// **'Local services and activities in Tbilisi, all in one app'**
  String get signupSlideWelcomeSubtitle;

  /// Signup slider slide 2 title
  ///
  /// In en, this message translates to:
  /// **'Book trusted locals'**
  String get signupSlideHabitsTitle;

  /// Signup slider slide 2 subtitle
  ///
  /// In en, this message translates to:
  /// **'Tours, classes, wellness and home help near you'**
  String get signupSlideHabitsSubtitle;

  /// Signup slider slide 3 title
  ///
  /// In en, this message translates to:
  /// **'Meet Gracy, your AI helper'**
  String get signupSlideAITitle;

  /// Signup slider slide 3 subtitle
  ///
  /// In en, this message translates to:
  /// **'Tell Gracy what you need and get matched in seconds'**
  String get signupSlideAISubtitle;

  /// Signup slider slide 4 title
  ///
  /// In en, this message translates to:
  /// **'Swap skills, meet people'**
  String get signupSlideCommunityTitle;

  /// Signup slider slide 4 subtitle
  ///
  /// In en, this message translates to:
  /// **'Join communities and share what you know'**
  String get signupSlideCommunitySubtitle;

  /// Greeting on the home screen with the user's first name
  ///
  /// In en, this message translates to:
  /// **'Hello {name} 👋'**
  String homeHelloGreeting(String name);

  /// Sub-heading under the home greeting
  ///
  /// In en, this message translates to:
  /// **'Discover services and people near you'**
  String get homeWelcomeTagline;

  /// Headline on the offer banner
  ///
  /// In en, this message translates to:
  /// **'{name}, a special offer awaits!'**
  String homeSpecialOfferAwaits(String name);

  /// Default offer banner title
  ///
  /// In en, this message translates to:
  /// **'Get 20% off your\nfirst booking!'**
  String get homeOfferTitle;

  /// Default offer banner subtitle
  ///
  /// In en, this message translates to:
  /// **'Valid until Oct 30'**
  String get homeOfferValidUntil;

  /// Swap section header
  ///
  /// In en, this message translates to:
  /// **'🔄 Top Swap Opportunities'**
  String get homeTopSwapOpportunities;

  /// Communities count badge on home
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 Community} other{{count} Communities}}'**
  String homeCommunitiesCount(int count);

  /// Communities browse all button
  ///
  /// In en, this message translates to:
  /// **'Browse All →'**
  String get homeBrowseAll;

  /// Services row CTA chip
  ///
  /// In en, this message translates to:
  /// **'More\nServices'**
  String get homeMoreServices;

  /// Tooltip when user taps their own service
  ///
  /// In en, this message translates to:
  /// **'This is your service. Manage it from My Services.'**
  String get homeMyServiceBadge;

  /// AI daily task card title
  ///
  /// In en, this message translates to:
  /// **'Gracy\'s Daily Task'**
  String get homeDailyTaskTitle;

  /// Day number badge on daily task card
  ///
  /// In en, this message translates to:
  /// **'Day {dayNum}'**
  String homeDailyTaskDay(int dayNum);

  /// Mark daily task done button
  ///
  /// In en, this message translates to:
  /// **'Mark Done'**
  String get homeDailyTaskMarkDone;

  /// Returning user banner with days since last visit
  ///
  /// In en, this message translates to:
  /// **'Welcome back! {days}d of new opportunities'**
  String homeWelcomeBackOpportunities(int days);

  /// Places filter chip
  ///
  /// In en, this message translates to:
  /// **'Nearby'**
  String get homeCategoryNearby;

  /// Places filter chip
  ///
  /// In en, this message translates to:
  /// **'Local'**
  String get homeCategoryLocal;

  /// Places filter chip
  ///
  /// In en, this message translates to:
  /// **'Convenient'**
  String get homeCategoryConvenient;

  /// Places filter chip
  ///
  /// In en, this message translates to:
  /// **'Central'**
  String get homeCategoryCentral;

  /// Discover badge on explore header
  ///
  /// In en, this message translates to:
  /// **'✦ Discover'**
  String get exploreDiscoverBadge;

  /// Explore screen header
  ///
  /// In en, this message translates to:
  /// **'Find the best\nservices near you'**
  String get exploreFindBest;

  /// Explore subtitle showing service count
  ///
  /// In en, this message translates to:
  /// **'{count}+ services available'**
  String exploreServicesAvailable(int count);

  /// Section header
  ///
  /// In en, this message translates to:
  /// **'Featured Professionals'**
  String get exploreFeaturedProfessionals;

  /// Provider card subtitle
  ///
  /// In en, this message translates to:
  /// **'Featured Professional'**
  String get exploreFeaturedProfessional;

  /// Section header
  ///
  /// In en, this message translates to:
  /// **'Browse Categories'**
  String get exploreBrowseCategories;

  /// Section header
  ///
  /// In en, this message translates to:
  /// **'All Services'**
  String get exploreAllServices;

  /// AI insight banner title
  ///
  /// In en, this message translates to:
  /// **'City Pulse'**
  String get exploreCityPulse;

  /// Tap-to-explore prompt on City Pulse banner
  ///
  /// In en, this message translates to:
  /// **'Tap to explore: {category} →'**
  String exploreTapToExplore(String category);

  /// Badge on the user's own service card
  ///
  /// In en, this message translates to:
  /// **'Your Listing'**
  String get categoryYourListing;

  /// Small badge shown on the user's own service cards in lists
  ///
  /// In en, this message translates to:
  /// **'Your Service'**
  String get homeYourServiceBadge;

  /// Section header on category items screen
  ///
  /// In en, this message translates to:
  /// **'More Providers'**
  String get categoryMoreProviders;

  /// Search results count
  ///
  /// In en, this message translates to:
  /// **'Showing {count} results'**
  String categoryShowingResults(int count);

  /// Search hint that includes the category name
  ///
  /// In en, this message translates to:
  /// **'Search {category}...'**
  String categorySearchHint(String category);

  /// No description provided for @profileNoBio.
  ///
  /// In en, this message translates to:
  /// **'No bio added'**
  String get profileNoBio;

  /// No description provided for @profileBusinessTools.
  ///
  /// In en, this message translates to:
  /// **'Business Tools'**
  String get profileBusinessTools;

  /// No description provided for @profileToolDashboard.
  ///
  /// In en, this message translates to:
  /// **'Dashboard'**
  String get profileToolDashboard;

  /// No description provided for @profileToolServices.
  ///
  /// In en, this message translates to:
  /// **'Services'**
  String get profileToolServices;

  /// No description provided for @profileToolAIPremium.
  ///
  /// In en, this message translates to:
  /// **'AI Premium'**
  String get profileToolAIPremium;

  /// No description provided for @profileToolRewards.
  ///
  /// In en, this message translates to:
  /// **'Rewards'**
  String get profileToolRewards;

  /// No description provided for @profileAIPremiumComingSoon.
  ///
  /// In en, this message translates to:
  /// **'AI Premium Tools coming soon!'**
  String get profileAIPremiumComingSoon;

  /// No description provided for @profileRewardsComingSoon.
  ///
  /// In en, this message translates to:
  /// **'Rewards coming soon!'**
  String get profileRewardsComingSoon;

  /// No description provided for @profileGeneralSettings.
  ///
  /// In en, this message translates to:
  /// **'General Settings'**
  String get profileGeneralSettings;

  /// No description provided for @profileAISetupGuide.
  ///
  /// In en, this message translates to:
  /// **'AI Setup Guide'**
  String get profileAISetupGuide;

  /// No description provided for @profileAISetupSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Generate your 7-Day Success Plan'**
  String get profileAISetupSubtitle;

  /// No description provided for @profilePersonalInfo.
  ///
  /// In en, this message translates to:
  /// **'Personal Information'**
  String get profilePersonalInfo;

  /// No description provided for @profileSupport.
  ///
  /// In en, this message translates to:
  /// **'Support'**
  String get profileSupport;

  /// No description provided for @tierFree.
  ///
  /// In en, this message translates to:
  /// **'Free'**
  String get tierFree;

  /// No description provided for @tierPlus.
  ///
  /// In en, this message translates to:
  /// **'Plus'**
  String get tierPlus;

  /// No description provided for @tierPro.
  ///
  /// In en, this message translates to:
  /// **'Pro'**
  String get tierPro;

  /// No description provided for @tierBusiness.
  ///
  /// In en, this message translates to:
  /// **'Business'**
  String get tierBusiness;

  /// No description provided for @securityLoginDetails.
  ///
  /// In en, this message translates to:
  /// **'Login Details'**
  String get securityLoginDetails;

  /// No description provided for @securityCurrentPassword.
  ///
  /// In en, this message translates to:
  /// **'Current Password'**
  String get securityCurrentPassword;

  /// No description provided for @securityNewPassword.
  ///
  /// In en, this message translates to:
  /// **'New Password'**
  String get securityNewPassword;

  /// No description provided for @securityConfirmPassword.
  ///
  /// In en, this message translates to:
  /// **'Confirm New Password'**
  String get securityConfirmPassword;

  /// No description provided for @securityChangePassword.
  ///
  /// In en, this message translates to:
  /// **'Change Password'**
  String get securityChangePassword;

  /// No description provided for @securityForgotPassword.
  ///
  /// In en, this message translates to:
  /// **'Forgot your password?'**
  String get securityForgotPassword;

  /// No description provided for @securityAdvanced.
  ///
  /// In en, this message translates to:
  /// **'Advanced Security'**
  String get securityAdvanced;

  /// No description provided for @securityBiometric.
  ///
  /// In en, this message translates to:
  /// **'Biometric Login'**
  String get securityBiometric;

  /// No description provided for @securityBiometricSubtitle.
  ///
  /// In en, this message translates to:
  /// **'FaceID / TouchID'**
  String get securityBiometricSubtitle;

  /// No description provided for @securityTwoFactor.
  ///
  /// In en, this message translates to:
  /// **'Two-Factor Authentication'**
  String get securityTwoFactor;

  /// No description provided for @security2FAComingSoon.
  ///
  /// In en, this message translates to:
  /// **'2FA Setup coming soon'**
  String get security2FAComingSoon;

  /// No description provided for @securityDeleteAccount.
  ///
  /// In en, this message translates to:
  /// **'Delete Account'**
  String get securityDeleteAccount;

  /// No description provided for @securityDeleteWarning.
  ///
  /// In en, this message translates to:
  /// **'This action is irreversible. All your data will be lost.'**
  String get securityDeleteWarning;

  /// No description provided for @securityDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get securityDelete;

  /// No description provided for @securityCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get securityCancel;

  /// No description provided for @securityPasswordMismatch.
  ///
  /// In en, this message translates to:
  /// **'New passwords do not match'**
  String get securityPasswordMismatch;

  /// No description provided for @securityPasswordTooShort.
  ///
  /// In en, this message translates to:
  /// **'New password must be at least 6 characters'**
  String get securityPasswordTooShort;

  /// No description provided for @securityEnterCurrent.
  ///
  /// In en, this message translates to:
  /// **'Please enter your current password'**
  String get securityEnterCurrent;

  /// No description provided for @securityPasswordUpdated.
  ///
  /// In en, this message translates to:
  /// **'Password updated successfully!'**
  String get securityPasswordUpdated;

  /// No description provided for @notifPush.
  ///
  /// In en, this message translates to:
  /// **'Push Notifications'**
  String get notifPush;

  /// No description provided for @notifPushSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Receive messages and booking updates'**
  String get notifPushSubtitle;

  /// No description provided for @notifEmail.
  ///
  /// In en, this message translates to:
  /// **'Email Notifications'**
  String get notifEmail;

  /// No description provided for @notifEmailSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Receive receipts and digests'**
  String get notifEmailSubtitle;

  /// No description provided for @notifPromo.
  ///
  /// In en, this message translates to:
  /// **'Promotional Offers'**
  String get notifPromo;

  /// No description provided for @notifPromoSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Coupons and news'**
  String get notifPromoSubtitle;

  /// No description provided for @langEnglish.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get langEnglish;

  /// No description provided for @langGeorgian.
  ///
  /// In en, this message translates to:
  /// **'Georgian'**
  String get langGeorgian;

  /// No description provided for @langRussian.
  ///
  /// In en, this message translates to:
  /// **'Russian'**
  String get langRussian;

  /// No description provided for @helpMyTickets.
  ///
  /// In en, this message translates to:
  /// **'My Tickets'**
  String get helpMyTickets;

  /// No description provided for @helpNoTickets.
  ///
  /// In en, this message translates to:
  /// **'No tickets yet'**
  String get helpNoTickets;

  /// No description provided for @helpContactSupport.
  ///
  /// In en, this message translates to:
  /// **'Contact Support'**
  String get helpContactSupport;

  /// No description provided for @helpSubject.
  ///
  /// In en, this message translates to:
  /// **'Subject'**
  String get helpSubject;

  /// No description provided for @helpMessage.
  ///
  /// In en, this message translates to:
  /// **'Message'**
  String get helpMessage;

  /// No description provided for @helpSubmitTicket.
  ///
  /// In en, this message translates to:
  /// **'Submit Ticket'**
  String get helpSubmitTicket;

  /// No description provided for @helpFillBoth.
  ///
  /// In en, this message translates to:
  /// **'Please fill subject and message'**
  String get helpFillBoth;

  /// No description provided for @helpTicketSubmitted.
  ///
  /// In en, this message translates to:
  /// **'Ticket submitted successfully!'**
  String get helpTicketSubmitted;

  /// No description provided for @helpSupportTicketDefault.
  ///
  /// In en, this message translates to:
  /// **'Support Ticket'**
  String get helpSupportTicketDefault;

  /// No description provided for @helpFaqCancelQuestion.
  ///
  /// In en, this message translates to:
  /// **'How do I cancel a booking?'**
  String get helpFaqCancelQuestion;

  /// No description provided for @helpFaqCancelAnswer.
  ///
  /// In en, this message translates to:
  /// **'Open Bookings, tap the booking and choose Cancel. Cancelling inside the free cancellation window costs nothing; after that, the booking fee isn\'t returned.'**
  String get helpFaqCancelAnswer;

  /// No description provided for @helpFaqRefundQuestion.
  ///
  /// In en, this message translates to:
  /// **'How do refunds work?'**
  String get helpFaqRefundQuestion;

  /// No description provided for @helpFaqRefundAnswer.
  ///
  /// In en, this message translates to:
  /// **'Your card is only used for LifeKit\'s booking fee. It\'s released if you cancel in time or the provider cancels. You pay the provider directly, so agree any refund of the service price with them. If something goes wrong, report it from the booking and our team will help.'**
  String get helpFaqRefundAnswer;

  /// No description provided for @walletWeeklyIncome.
  ///
  /// In en, this message translates to:
  /// **'Weekly Income'**
  String get walletWeeklyIncome;

  /// No description provided for @walletPoints.
  ///
  /// In en, this message translates to:
  /// **'Points'**
  String get walletPoints;

  /// No description provided for @walletPointsOf.
  ///
  /// In en, this message translates to:
  /// **'of {total}'**
  String walletPointsOf(String total);

  /// No description provided for @walletAddMoney.
  ///
  /// In en, this message translates to:
  /// **'Add Money'**
  String get walletAddMoney;

  /// No description provided for @walletSetupPayouts.
  ///
  /// In en, this message translates to:
  /// **'Setup Payouts'**
  String get walletSetupPayouts;

  /// No description provided for @walletScan.
  ///
  /// In en, this message translates to:
  /// **'Scan'**
  String get walletScan;

  /// No description provided for @walletTransactionHistory.
  ///
  /// In en, this message translates to:
  /// **'Transaction History'**
  String get walletTransactionHistory;

  /// No description provided for @walletSuccess.
  ///
  /// In en, this message translates to:
  /// **'Success'**
  String get walletSuccess;

  /// No description provided for @walletEnterAmount.
  ///
  /// In en, this message translates to:
  /// **'Enter amount'**
  String get walletEnterAmount;

  /// No description provided for @walletEnterValidAmount.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid amount.'**
  String get walletEnterValidAmount;

  /// No description provided for @walletAmountExceeds.
  ///
  /// In en, this message translates to:
  /// **'Amount exceeds balance.'**
  String get walletAmountExceeds;

  /// No description provided for @walletWithdrawalCompleted.
  ///
  /// In en, this message translates to:
  /// **'Withdrawal completed.'**
  String get walletWithdrawalCompleted;

  /// No description provided for @walletSetupFailed.
  ///
  /// In en, this message translates to:
  /// **'Setup failed: {error}'**
  String walletSetupFailed(String error);

  /// No description provided for @walletWithdrawFailed.
  ///
  /// In en, this message translates to:
  /// **'Withdraw failed: {error}'**
  String walletWithdrawFailed(String error);

  /// No description provided for @feedsTabFeeds.
  ///
  /// In en, this message translates to:
  /// **'Feeds'**
  String get feedsTabFeeds;

  /// No description provided for @feedsTabEvents.
  ///
  /// In en, this message translates to:
  /// **'Events'**
  String get feedsTabEvents;

  /// No description provided for @feedsWhatsOnYourMind.
  ///
  /// In en, this message translates to:
  /// **'What\'s on your mind?'**
  String get feedsWhatsOnYourMind;

  /// No description provided for @feedsPhoto.
  ///
  /// In en, this message translates to:
  /// **'Photo'**
  String get feedsPhoto;

  /// No description provided for @feedsTag.
  ///
  /// In en, this message translates to:
  /// **'Tag'**
  String get feedsTag;

  /// No description provided for @feedsPost.
  ///
  /// In en, this message translates to:
  /// **'Post'**
  String get feedsPost;

  /// No description provided for @feedsCreatePost.
  ///
  /// In en, this message translates to:
  /// **'Create Post'**
  String get feedsCreatePost;

  /// No description provided for @feedsAddTitleOptional.
  ///
  /// In en, this message translates to:
  /// **'Add a title (optional)'**
  String get feedsAddTitleOptional;

  /// No description provided for @feedsTrending.
  ///
  /// In en, this message translates to:
  /// **'Trending'**
  String get feedsTrending;

  /// No description provided for @feedsLive.
  ///
  /// In en, this message translates to:
  /// **'LIVE'**
  String get feedsLive;

  /// No description provided for @feedsTrendingSkillOffer.
  ///
  /// In en, this message translates to:
  /// **'Skill Offer'**
  String get feedsTrendingSkillOffer;

  /// No description provided for @feedsTrendingTips.
  ///
  /// In en, this message translates to:
  /// **'Tips'**
  String get feedsTrendingTips;

  /// No description provided for @feedsTrendingSwap.
  ///
  /// In en, this message translates to:
  /// **'Swap'**
  String get feedsTrendingSwap;

  /// No description provided for @feedsTrendingLookingFor.
  ///
  /// In en, this message translates to:
  /// **'Looking For'**
  String get feedsTrendingLookingFor;

  /// No description provided for @feedsTrendingServices.
  ///
  /// In en, this message translates to:
  /// **'Services'**
  String get feedsTrendingServices;

  /// No description provided for @feedsReportPost.
  ///
  /// In en, this message translates to:
  /// **'Report Post'**
  String get feedsReportPost;

  /// No description provided for @feedsPostReported.
  ///
  /// In en, this message translates to:
  /// **'Post reported. Thank you.'**
  String get feedsPostReported;

  /// No description provided for @profilePrivacyPolicy.
  ///
  /// In en, this message translates to:
  /// **'Privacy Policy'**
  String get profilePrivacyPolicy;

  /// No description provided for @profileTermsOfService.
  ///
  /// In en, this message translates to:
  /// **'Terms of Service'**
  String get profileTermsOfService;

  /// No description provided for @feedsBlockUser.
  ///
  /// In en, this message translates to:
  /// **'Block user'**
  String get feedsBlockUser;

  /// No description provided for @feedsBlockUserConfirm.
  ///
  /// In en, this message translates to:
  /// **'You won\'t see each other\'s posts. You can unblock them anytime in Profile → Security → Blocked users.'**
  String get feedsBlockUserConfirm;

  /// No description provided for @feedsUserBlocked.
  ///
  /// In en, this message translates to:
  /// **'User blocked.'**
  String get feedsUserBlocked;

  /// No description provided for @feedsActionFailed.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong. Please try again.'**
  String get feedsActionFailed;

  /// No description provided for @feedsShare.
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get feedsShare;

  /// No description provided for @feedsSharedFromLifeKit.
  ///
  /// In en, this message translates to:
  /// **'Shared from LifeKit'**
  String get feedsSharedFromLifeKit;

  /// No description provided for @feedsDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get feedsDelete;

  /// No description provided for @feedsPostDeleted.
  ///
  /// In en, this message translates to:
  /// **'Post deleted'**
  String get feedsPostDeleted;

  /// No description provided for @feedsDeleteFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to delete post: {error}'**
  String feedsDeleteFailed(String error);

  /// No description provided for @feedsLikeFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to update like: {error}'**
  String feedsLikeFailed(String error);

  /// No description provided for @feedsBookmarkFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to update bookmark: {error}'**
  String feedsBookmarkFailed(String error);

  /// No description provided for @feedsJustNow.
  ///
  /// In en, this message translates to:
  /// **'Just now'**
  String get feedsJustNow;

  /// No description provided for @feedsMinAgo.
  ///
  /// In en, this message translates to:
  /// **'{count}m ago'**
  String feedsMinAgo(int count);

  /// No description provided for @feedsHourAgo.
  ///
  /// In en, this message translates to:
  /// **'{count}h ago'**
  String feedsHourAgo(int count);

  /// No description provided for @feedsDayAgo.
  ///
  /// In en, this message translates to:
  /// **'{count}d ago'**
  String feedsDayAgo(int count);

  /// No description provided for @eventsSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search events...'**
  String get eventsSearchHint;

  /// No description provided for @eventsPopularToday.
  ///
  /// In en, this message translates to:
  /// **'Popular Today'**
  String get eventsPopularToday;

  /// No description provided for @eventsSearchResults.
  ///
  /// In en, this message translates to:
  /// **'Search Results'**
  String get eventsSearchResults;

  /// No description provided for @eventsNoFoundFor.
  ///
  /// In en, this message translates to:
  /// **'No events found for \"{query}\"'**
  String eventsNoFoundFor(String query);

  /// No description provided for @eventsNoInCategory.
  ///
  /// In en, this message translates to:
  /// **'No events in this category'**
  String get eventsNoInCategory;

  /// No description provided for @eventsCatAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get eventsCatAll;

  /// No description provided for @eventsCatTheatre.
  ///
  /// In en, this message translates to:
  /// **'Theatre'**
  String get eventsCatTheatre;

  /// No description provided for @eventsCatSport.
  ///
  /// In en, this message translates to:
  /// **'Sport'**
  String get eventsCatSport;

  /// No description provided for @eventsCatFestival.
  ///
  /// In en, this message translates to:
  /// **'Festival'**
  String get eventsCatFestival;

  /// No description provided for @eventsCatTourism.
  ///
  /// In en, this message translates to:
  /// **'Tourism'**
  String get eventsCatTourism;

  /// No description provided for @eventsCatMusic.
  ///
  /// In en, this message translates to:
  /// **'Music'**
  String get eventsCatMusic;

  /// No description provided for @eventsCatFood.
  ///
  /// In en, this message translates to:
  /// **'Food'**
  String get eventsCatFood;

  /// No description provided for @chatsTitle.
  ///
  /// In en, this message translates to:
  /// **'Messages'**
  String get chatsTitle;

  /// No description provided for @chatsSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search for chats or services...'**
  String get chatsSearchHint;

  /// No description provided for @chatsRecentContacts.
  ///
  /// In en, this message translates to:
  /// **'Recent Contacts'**
  String get chatsRecentContacts;

  /// No description provided for @chatsTabActive.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get chatsTabActive;

  /// No description provided for @chatsTabFinished.
  ///
  /// In en, this message translates to:
  /// **'Finished'**
  String get chatsTabFinished;

  /// No description provided for @chatsNoActive.
  ///
  /// In en, this message translates to:
  /// **'No active conversations right now'**
  String get chatsNoActive;

  /// No description provided for @chatsPastWillAppear.
  ///
  /// In en, this message translates to:
  /// **'Your past chats will appear here'**
  String get chatsPastWillAppear;

  /// No description provided for @chatsStartingNewComingSoon.
  ///
  /// In en, this message translates to:
  /// **'Starting a new conversation is coming soon!'**
  String get chatsStartingNewComingSoon;

  /// No description provided for @chatsNoMessagesYet.
  ///
  /// In en, this message translates to:
  /// **'No messages yet'**
  String get chatsNoMessagesYet;

  /// No description provided for @chatsGeneral.
  ///
  /// In en, this message translates to:
  /// **'General'**
  String get chatsGeneral;

  /// No description provided for @chatsJustNow.
  ///
  /// In en, this message translates to:
  /// **'Just now'**
  String get chatsJustNow;

  /// No description provided for @chatsYesterday.
  ///
  /// In en, this message translates to:
  /// **'Yesterday'**
  String get chatsYesterday;

  /// No description provided for @actionSheetWhatToDo.
  ///
  /// In en, this message translates to:
  /// **'What would you like to do?'**
  String get actionSheetWhatToDo;

  /// No description provided for @actionBookService.
  ///
  /// In en, this message translates to:
  /// **'Book Service'**
  String get actionBookService;

  /// No description provided for @actionBookServiceSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Request & schedule'**
  String get actionBookServiceSubtitle;

  /// No description provided for @actionSkillSwap.
  ///
  /// In en, this message translates to:
  /// **'Skill Swap'**
  String get actionSkillSwap;

  /// No description provided for @actionSkillSwapSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Trade skills, no money'**
  String get actionSkillSwapSubtitle;

  /// No description provided for @actionNoCash.
  ///
  /// In en, this message translates to:
  /// **'✨ No cash'**
  String get actionNoCash;

  /// No description provided for @badgeSwappable.
  ///
  /// In en, this message translates to:
  /// **'Swappable'**
  String get badgeSwappable;

  /// No description provided for @providerDescription.
  ///
  /// In en, this message translates to:
  /// **'Service Description'**
  String get providerDescription;

  /// No description provided for @providerNoDescription.
  ///
  /// In en, this message translates to:
  /// **'No description available.'**
  String get providerNoDescription;

  /// No description provided for @providerAboutProvider.
  ///
  /// In en, this message translates to:
  /// **'About Provider'**
  String get providerAboutProvider;

  /// No description provided for @providerDefaultBio.
  ///
  /// In en, this message translates to:
  /// **'Professional service provider on LifeKit.'**
  String get providerDefaultBio;

  /// No description provided for @providerInstantConfirmation.
  ///
  /// In en, this message translates to:
  /// **'Instant Confirmation'**
  String get providerInstantConfirmation;

  /// No description provided for @providerVerifiedProvider.
  ///
  /// In en, this message translates to:
  /// **'Verified Provider'**
  String get providerVerifiedProvider;

  /// No description provided for @providerTabAbout.
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get providerTabAbout;

  /// No description provided for @providerTabReviews.
  ///
  /// In en, this message translates to:
  /// **'Reviews'**
  String get providerTabReviews;

  /// No description provided for @providerTabAvailability.
  ///
  /// In en, this message translates to:
  /// **'Availability'**
  String get providerTabAvailability;

  /// No description provided for @providerTabServices.
  ///
  /// In en, this message translates to:
  /// **'Services'**
  String get providerTabServices;

  /// No description provided for @providerSearchServicesHint.
  ///
  /// In en, this message translates to:
  /// **'Search services...'**
  String get providerSearchServicesHint;

  /// No description provided for @providerBookThisService.
  ///
  /// In en, this message translates to:
  /// **'Book This Service'**
  String get providerBookThisService;

  /// No description provided for @providerRestrictedTitle.
  ///
  /// In en, this message translates to:
  /// **'Restricted'**
  String get providerRestrictedTitle;

  /// No description provided for @providerRestrictedBody.
  ///
  /// In en, this message translates to:
  /// **'You cannot book your own service.'**
  String get providerRestrictedBody;

  /// No description provided for @providerOk.
  ///
  /// In en, this message translates to:
  /// **'OK'**
  String get providerOk;

  /// No description provided for @providerOnlineRemote.
  ///
  /// In en, this message translates to:
  /// **'Online/Remote'**
  String get providerOnlineRemote;

  /// No description provided for @providerProviderFallback.
  ///
  /// In en, this message translates to:
  /// **'Provider'**
  String get providerProviderFallback;

  /// No description provided for @providerSharedToFeed.
  ///
  /// In en, this message translates to:
  /// **'Service shared to feed'**
  String get providerSharedToFeed;

  /// No description provided for @providerShareFailed.
  ///
  /// In en, this message translates to:
  /// **'Unable to share service'**
  String get providerShareFailed;

  /// No description provided for @providerPriceVaries.
  ///
  /// In en, this message translates to:
  /// **'Price Varies'**
  String get providerPriceVaries;

  /// No description provided for @providerBookNow.
  ///
  /// In en, this message translates to:
  /// **'Book Now'**
  String get providerBookNow;

  /// No description provided for @providerRatingsSummary.
  ///
  /// In en, this message translates to:
  /// **'Ratings Summary'**
  String get providerRatingsSummary;

  /// No description provided for @providerUserFallback.
  ///
  /// In en, this message translates to:
  /// **'User'**
  String get providerUserFallback;

  /// No description provided for @providerVerifiedService.
  ///
  /// In en, this message translates to:
  /// **'Verified booking'**
  String get providerVerifiedService;

  /// No description provided for @providerNoReviews.
  ///
  /// In en, this message translates to:
  /// **'No reviews yet'**
  String get providerNoReviews;

  /// No description provided for @providerBeFirstReview.
  ///
  /// In en, this message translates to:
  /// **'Reviews appear here after completed bookings.'**
  String providerBeFirstReview(int points);

  /// No description provided for @bookTitle.
  ///
  /// In en, this message translates to:
  /// **'Book Service'**
  String get bookTitle;

  /// No description provided for @bookQuickSelect.
  ///
  /// In en, this message translates to:
  /// **'Quick Select'**
  String get bookQuickSelect;

  /// No description provided for @bookToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get bookToday;

  /// No description provided for @bookTomorrow.
  ///
  /// In en, this message translates to:
  /// **'Tomorrow'**
  String get bookTomorrow;

  /// No description provided for @bookThisWeekend.
  ///
  /// In en, this message translates to:
  /// **'This Weekend'**
  String get bookThisWeekend;

  /// No description provided for @bookTotal.
  ///
  /// In en, this message translates to:
  /// **'Total'**
  String get bookTotal;

  /// No description provided for @bookNow.
  ///
  /// In en, this message translates to:
  /// **'Book Now'**
  String get bookNow;

  /// No description provided for @bookLoadingAvailability.
  ///
  /// In en, this message translates to:
  /// **'Loading availability...'**
  String get bookLoadingAvailability;

  /// No description provided for @bookSelectDate.
  ///
  /// In en, this message translates to:
  /// **'Please select a date'**
  String get bookSelectDate;

  /// No description provided for @bookSelectAtLeastOneOption.
  ///
  /// In en, this message translates to:
  /// **'Please select at least one service option.'**
  String get bookSelectAtLeastOneOption;

  /// No description provided for @bookNoUpcomingAvailability.
  ///
  /// In en, this message translates to:
  /// **'No upcoming availability yet'**
  String get bookNoUpcomingAvailability;

  /// No description provided for @bookProviderOffDay.
  ///
  /// In en, this message translates to:
  /// **'Provider is off that day. Next available: {date}'**
  String bookProviderOffDay(String date);

  /// No description provided for @bookUseNext.
  ///
  /// In en, this message translates to:
  /// **'Use Next'**
  String get bookUseNext;

  /// No description provided for @bookTimeConflict.
  ///
  /// In en, this message translates to:
  /// **'This time slot is already booked.'**
  String get bookTimeConflict;

  /// No description provided for @bookSelectTime.
  ///
  /// In en, this message translates to:
  /// **'Select Time'**
  String get bookSelectTime;

  /// No description provided for @bookCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get bookCancel;

  /// No description provided for @bookDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get bookDone;

  /// No description provided for @bookGotIt.
  ///
  /// In en, this message translates to:
  /// **'Got it'**
  String get bookGotIt;

  /// No description provided for @bookNoTimeSlots.
  ///
  /// In en, this message translates to:
  /// **'No available time slots'**
  String get bookNoTimeSlots;

  /// No description provided for @bookHoldOn.
  ///
  /// In en, this message translates to:
  /// **'Hold on'**
  String get bookHoldOn;

  /// No description provided for @bookSuccess.
  ///
  /// In en, this message translates to:
  /// **'Success'**
  String get bookSuccess;

  /// No description provided for @bookCommentSaved.
  ///
  /// In en, this message translates to:
  /// **'Comment saved!'**
  String get bookCommentSaved;

  /// No description provided for @bookServiceType.
  ///
  /// In en, this message translates to:
  /// **'Service Type'**
  String get bookServiceType;

  /// No description provided for @bookTypeDefault.
  ///
  /// In en, this message translates to:
  /// **'As listed'**
  String get bookTypeDefault;

  /// No description provided for @bookTypeHome.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get bookTypeHome;

  /// No description provided for @bookTypeOutdoor.
  ///
  /// In en, this message translates to:
  /// **'Outdoor'**
  String get bookTypeOutdoor;

  /// No description provided for @bookFixed.
  ///
  /// In en, this message translates to:
  /// **'Fixed'**
  String get bookFixed;

  /// No description provided for @bookSelectServiceOptions.
  ///
  /// In en, this message translates to:
  /// **'Select Service Options'**
  String get bookSelectServiceOptions;

  /// No description provided for @bookMoreServices.
  ///
  /// In en, this message translates to:
  /// **'More Services'**
  String get bookMoreServices;

  /// No description provided for @bookServiceTime.
  ///
  /// In en, this message translates to:
  /// **'Service Time'**
  String get bookServiceTime;

  /// No description provided for @bookAddInstructions.
  ///
  /// In en, this message translates to:
  /// **'Add special instructions...'**
  String get bookAddInstructions;

  /// No description provided for @swapTitle.
  ///
  /// In en, this message translates to:
  /// **'Skill Swap'**
  String get swapTitle;

  /// No description provided for @swapPoweredBy.
  ///
  /// In en, this message translates to:
  /// **'Powered by Gracy'**
  String get swapPoweredBy;

  /// No description provided for @swapSelectServiceType.
  ///
  /// In en, this message translates to:
  /// **'Select service type'**
  String get swapSelectServiceType;

  /// No description provided for @swapBiDirectional.
  ///
  /// In en, this message translates to:
  /// **'Bi-directional AI matching '**
  String get swapBiDirectional;

  /// No description provided for @swapBiDirectionalDesc.
  ///
  /// In en, this message translates to:
  /// **'finds providers who want what you offer AND offer what you want.'**
  String get swapBiDirectionalDesc;

  /// No description provided for @swapSelectYours.
  ///
  /// In en, this message translates to:
  /// **'Select Yours'**
  String get swapSelectYours;

  /// No description provided for @swapSelectTarget.
  ///
  /// In en, this message translates to:
  /// **'Select Target'**
  String get swapSelectTarget;

  /// No description provided for @swapLookingForSkill.
  ///
  /// In en, this message translates to:
  /// **'Looking for a skill'**
  String get swapLookingForSkill;

  /// No description provided for @swapProposeTo.
  ///
  /// In en, this message translates to:
  /// **'Propose Swap to {name}'**
  String swapProposeTo(String name);

  /// No description provided for @swapFindOtherMatches.
  ///
  /// In en, this message translates to:
  /// **'Find Other AI Matches'**
  String get swapFindOtherMatches;

  /// No description provided for @swapFindMatch.
  ///
  /// In en, this message translates to:
  /// **'Find AI Match'**
  String get swapFindMatch;

  /// No description provided for @swapBrowseBoard.
  ///
  /// In en, this message translates to:
  /// **'Browse Swap Board'**
  String get swapBrowseBoard;

  /// No description provided for @swapSelectSkillToOffer.
  ///
  /// In en, this message translates to:
  /// **'Select a skill to offer'**
  String get swapSelectSkillToOffer;

  /// No description provided for @swapNoServicesCreateFirst.
  ///
  /// In en, this message translates to:
  /// **'No services found. Create a service first.'**
  String get swapNoServicesCreateFirst;

  /// No description provided for @swapSelectSkillCategory.
  ///
  /// In en, this message translates to:
  /// **'Select Skill Category'**
  String get swapSelectSkillCategory;

  /// No description provided for @swapMatchFound.
  ///
  /// In en, this message translates to:
  /// **'Match Found!'**
  String get swapMatchFound;

  /// No description provided for @swapAiMatchingFor.
  ///
  /// In en, this message translates to:
  /// **'AI matching for'**
  String get swapAiMatchingFor;

  /// No description provided for @swapMeLabel.
  ///
  /// In en, this message translates to:
  /// **'Me'**
  String get swapMeLabel;

  /// No description provided for @swapNoProvidersFound.
  ///
  /// In en, this message translates to:
  /// **'No providers found'**
  String get swapNoProvidersFound;

  /// No description provided for @swapTryDifferentCategory.
  ///
  /// In en, this message translates to:
  /// **'Try a different skill category'**
  String get swapTryDifferentCategory;

  /// No description provided for @swapAiMatched.
  ///
  /// In en, this message translates to:
  /// **'AI Matched'**
  String get swapAiMatched;

  /// No description provided for @swapMatchTag.
  ///
  /// In en, this message translates to:
  /// **'Match'**
  String get swapMatchTag;

  /// No description provided for @swapRatingNew.
  ///
  /// In en, this message translates to:
  /// **'New'**
  String get swapRatingNew;

  /// No description provided for @swapOtherAiMatches.
  ///
  /// In en, this message translates to:
  /// **'Other AI Matches'**
  String get swapOtherAiMatches;

  /// No description provided for @swapUserFallback.
  ///
  /// In en, this message translates to:
  /// **'User'**
  String get swapUserFallback;

  /// No description provided for @swapSendProposal.
  ///
  /// In en, this message translates to:
  /// **'Send Swap Proposal'**
  String get swapSendProposal;

  /// No description provided for @swapYouOffer.
  ///
  /// In en, this message translates to:
  /// **'You offer'**
  String get swapYouOffer;

  /// No description provided for @swapYouReceive.
  ///
  /// In en, this message translates to:
  /// **'You receive'**
  String get swapYouReceive;

  /// No description provided for @swapPreferredDate.
  ///
  /// In en, this message translates to:
  /// **'Preferred Date'**
  String get swapPreferredDate;

  /// No description provided for @swapMessagePlaceholder.
  ///
  /// In en, this message translates to:
  /// **'E.g. \"Happy to be flexible on timing, let me know!\"'**
  String get swapMessagePlaceholder;

  /// No description provided for @swapSendProposalBtn.
  ///
  /// In en, this message translates to:
  /// **'Send Proposal'**
  String get swapSendProposalBtn;

  /// No description provided for @swapProposalSent.
  ///
  /// In en, this message translates to:
  /// **'Swap Proposal Sent!'**
  String get swapProposalSent;

  /// No description provided for @swapAcceptedToast.
  ///
  /// In en, this message translates to:
  /// **'Swap Accepted! Check your bookings.'**
  String get swapAcceptedToast;

  /// No description provided for @swapDeclinedToast.
  ///
  /// In en, this message translates to:
  /// **'Swap declined.'**
  String get swapDeclinedToast;

  /// No description provided for @swapCancelledToast.
  ///
  /// In en, this message translates to:
  /// **'Swap proposal cancelled.'**
  String get swapCancelledToast;

  /// No description provided for @swapBookingNotFound.
  ///
  /// In en, this message translates to:
  /// **'Booking not found for this swap.'**
  String get swapBookingNotFound;

  /// No description provided for @swapSelectServiceToOffer.
  ///
  /// In en, this message translates to:
  /// **'Please select a service you want to offer.'**
  String get swapSelectServiceToOffer;

  /// No description provided for @swapSelectSkillLookingFor.
  ///
  /// In en, this message translates to:
  /// **'Please select a skill you are looking for.'**
  String get swapSelectSkillLookingFor;

  /// No description provided for @swapServiceFallback.
  ///
  /// In en, this message translates to:
  /// **'Service'**
  String get swapServiceFallback;

  /// No description provided for @swapProviderFallback.
  ///
  /// In en, this message translates to:
  /// **'Provider'**
  String get swapProviderFallback;

  /// No description provided for @swapDirectSelection.
  ///
  /// In en, this message translates to:
  /// **'Direct service selection'**
  String get swapDirectSelection;

  /// No description provided for @swapPotentialMatch.
  ///
  /// In en, this message translates to:
  /// **'Potential match'**
  String get swapPotentialMatch;

  /// No description provided for @swapGoodMatch.
  ///
  /// In en, this message translates to:
  /// **'Good complementary match'**
  String get swapGoodMatch;

  /// No description provided for @swapUnknown.
  ///
  /// In en, this message translates to:
  /// **'Unknown'**
  String get swapUnknown;

  /// No description provided for @swapBoardTitle.
  ///
  /// In en, this message translates to:
  /// **'Swap Board'**
  String get swapBoardTitle;

  /// No description provided for @swapBoardSubtitle.
  ///
  /// In en, this message translates to:
  /// **'AI-ranked matches for you'**
  String get swapBoardSubtitle;

  /// No description provided for @swapTabDiscover.
  ///
  /// In en, this message translates to:
  /// **'Discover'**
  String get swapTabDiscover;

  /// No description provided for @swapTabIncoming.
  ///
  /// In en, this message translates to:
  /// **'Incoming'**
  String get swapTabIncoming;

  /// No description provided for @swapTabOutgoing.
  ///
  /// In en, this message translates to:
  /// **'Outgoing'**
  String get swapTabOutgoing;

  /// No description provided for @swapNoSwapsYet.
  ///
  /// In en, this message translates to:
  /// **'No swaps yet'**
  String get swapNoSwapsYet;

  /// No description provided for @swapEnableHint.
  ///
  /// In en, this message translates to:
  /// **'Enable Skill Swap on your services and others will appear here!'**
  String get swapEnableHint;

  /// No description provided for @swapPeopleLookingToTrade.
  ///
  /// In en, this message translates to:
  /// **'People actively looking to trade skills'**
  String get swapPeopleLookingToTrade;

  /// No description provided for @swapServicesFromProviders.
  ///
  /// In en, this message translates to:
  /// **'Services from providers willing to trade'**
  String get swapServicesFromProviders;

  /// No description provided for @swapNoIncoming.
  ///
  /// In en, this message translates to:
  /// **'No incoming proposals'**
  String get swapNoIncoming;

  /// No description provided for @swapIncomingHint.
  ///
  /// In en, this message translates to:
  /// **'Proposals will appear here'**
  String get swapIncomingHint;

  /// No description provided for @swapNoOutgoing.
  ///
  /// In en, this message translates to:
  /// **'No outgoing proposals'**
  String get swapNoOutgoing;

  /// No description provided for @swapOutgoingHint.
  ///
  /// In en, this message translates to:
  /// **'Start by finding a match!'**
  String get swapOutgoingHint;

  /// No description provided for @swapPriceOnRequest.
  ///
  /// In en, this message translates to:
  /// **'Price on request'**
  String get swapPriceOnRequest;

  /// No description provided for @swapMyServiceMessage.
  ///
  /// In en, this message translates to:
  /// **'This is your service. Manage it from My Services.'**
  String get swapMyServiceMessage;

  /// No description provided for @swapUntitled.
  ///
  /// In en, this message translates to:
  /// **'Untitled'**
  String get swapUntitled;

  /// No description provided for @swapDecline.
  ///
  /// In en, this message translates to:
  /// **'Decline'**
  String get swapDecline;

  /// No description provided for @swapYoursLabel.
  ///
  /// In en, this message translates to:
  /// **'Yours'**
  String get swapYoursLabel;

  /// No description provided for @swapYourServiceBadge.
  ///
  /// In en, this message translates to:
  /// **'Your Service'**
  String get swapYourServiceBadge;

  /// No description provided for @bookingsMyBookings.
  ///
  /// In en, this message translates to:
  /// **'My Bookings'**
  String get bookingsMyBookings;

  /// No description provided for @bookingsClientRequests.
  ///
  /// In en, this message translates to:
  /// **'Client Requests'**
  String get bookingsClientRequests;

  /// No description provided for @bookingsMySwaps.
  ///
  /// In en, this message translates to:
  /// **'My Swaps'**
  String get bookingsMySwaps;

  /// No description provided for @bookingsNoneYet.
  ///
  /// In en, this message translates to:
  /// **'No service booked yet.'**
  String get bookingsNoneYet;

  /// No description provided for @bookingsFilterOngoing.
  ///
  /// In en, this message translates to:
  /// **'Ongoing'**
  String get bookingsFilterOngoing;

  /// No description provided for @bookingsFilterCompleted.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get bookingsFilterCompleted;

  /// No description provided for @bookingsFilterUpcoming.
  ///
  /// In en, this message translates to:
  /// **'Upcoming'**
  String get bookingsFilterUpcoming;

  /// No description provided for @bookingsNoRequestsYet.
  ///
  /// In en, this message translates to:
  /// **'No requests received yet.'**
  String get bookingsNoRequestsYet;

  /// No description provided for @bookingsProviderFallback.
  ///
  /// In en, this message translates to:
  /// **'Provider'**
  String get bookingsProviderFallback;

  /// No description provided for @bookingsClientFallback.
  ///
  /// In en, this message translates to:
  /// **'Client'**
  String get bookingsClientFallback;

  /// No description provided for @bookingsUpcomingDue.
  ///
  /// In en, this message translates to:
  /// **'Upcoming Due'**
  String get bookingsUpcomingDue;

  /// No description provided for @bookingsWaitingApproval.
  ///
  /// In en, this message translates to:
  /// **'Waiting Approval'**
  String get bookingsWaitingApproval;

  /// No description provided for @bookingsSkillSwap.
  ///
  /// In en, this message translates to:
  /// **'Skill Swap'**
  String get bookingsSkillSwap;

  /// No description provided for @bookingsMessageForDetails.
  ///
  /// In en, this message translates to:
  /// **'Message provider for details'**
  String get bookingsMessageForDetails;

  /// No description provided for @bookingsTrackStatus.
  ///
  /// In en, this message translates to:
  /// **'Track Status'**
  String get bookingsTrackStatus;

  /// No description provided for @bookingsReject.
  ///
  /// In en, this message translates to:
  /// **'Reject'**
  String get bookingsReject;

  /// No description provided for @bookingsAccept.
  ///
  /// In en, this message translates to:
  /// **'Accept'**
  String get bookingsAccept;

  /// No description provided for @bookingsRequestAccepted.
  ///
  /// In en, this message translates to:
  /// **'Request Accepted! Client notified.'**
  String get bookingsRequestAccepted;

  /// No description provided for @bookingsRequestRejected.
  ///
  /// In en, this message translates to:
  /// **'Request Rejected.'**
  String get bookingsRequestRejected;

  /// No description provided for @bookingsOverdue.
  ///
  /// In en, this message translates to:
  /// **'OVERDUE'**
  String get bookingsOverdue;

  /// No description provided for @bookingsActiveAndPastSwaps.
  ///
  /// In en, this message translates to:
  /// **'Active & Past Swaps'**
  String get bookingsActiveAndPastSwaps;

  /// No description provided for @bookingsPendingSwap.
  ///
  /// In en, this message translates to:
  /// **'{count} Pending Swap Proposal'**
  String bookingsPendingSwap(int count);

  /// No description provided for @bookingsPendingSwaps.
  ///
  /// In en, this message translates to:
  /// **'{count} Pending Swap Proposals'**
  String bookingsPendingSwaps(int count);

  /// No description provided for @bookingsTapToView.
  ///
  /// In en, this message translates to:
  /// **'Tap to view and respond'**
  String get bookingsTapToView;

  /// No description provided for @bookingsTapToViewSent.
  ///
  /// In en, this message translates to:
  /// **'Tap to view your sent proposals'**
  String get bookingsTapToViewSent;

  /// No description provided for @bookingsServiceFallback.
  ///
  /// In en, this message translates to:
  /// **'Service'**
  String get bookingsServiceFallback;

  /// No description provided for @bookingsPartnerFallback.
  ///
  /// In en, this message translates to:
  /// **'Partner'**
  String get bookingsPartnerFallback;

  /// No description provided for @bookingsSwapActive.
  ///
  /// In en, this message translates to:
  /// **'Swap Active'**
  String get bookingsSwapActive;

  /// No description provided for @bookingsAwaiting.
  ///
  /// In en, this message translates to:
  /// **'Awaiting'**
  String get bookingsAwaiting;

  /// No description provided for @bookingsSwapBadge.
  ///
  /// In en, this message translates to:
  /// **'SWAP'**
  String get bookingsSwapBadge;

  /// No description provided for @bookingsMessage.
  ///
  /// In en, this message translates to:
  /// **'Message'**
  String get bookingsMessage;

  /// No description provided for @bookingsMarkDone.
  ///
  /// In en, this message translates to:
  /// **'Mark Done'**
  String get bookingsMarkDone;

  /// No description provided for @bookingsNoSwapsYet.
  ///
  /// In en, this message translates to:
  /// **'No Swaps Yet'**
  String get bookingsNoSwapsYet;

  /// No description provided for @bookingsBrowseSwapBoard.
  ///
  /// In en, this message translates to:
  /// **'Browse Swap Board'**
  String get bookingsBrowseSwapBoard;

  /// No description provided for @aiGracyGreeting.
  ///
  /// In en, this message translates to:
  /// **'Hello! I\'m Gracy, your LifeKit assistant — here to help you discover services, find your community, and make the most of your day. What can I do for you?'**
  String get aiGracyGreeting;

  /// No description provided for @aiAlwaysHereForYou.
  ///
  /// In en, this message translates to:
  /// **'Always here for you'**
  String get aiAlwaysHereForYou;

  /// No description provided for @aiMessageHint.
  ///
  /// In en, this message translates to:
  /// **'Message Gracy…'**
  String get aiMessageHint;

  /// No description provided for @aiGenericError.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong. Please try again.'**
  String get aiGenericError;

  /// No description provided for @aiFallbackReply.
  ///
  /// In en, this message translates to:
  /// **'Sorry, I could not get a response.'**
  String get aiFallbackReply;

  /// No description provided for @aiProFeatureTitle.
  ///
  /// In en, this message translates to:
  /// **'Unlock Gracy'**
  String get aiProFeatureTitle;

  /// No description provided for @aiProFeatureBody.
  ///
  /// In en, this message translates to:
  /// **'Gracy, your AI guide, comes with LifeKit Plus and Helper Pro, and during your launch trial. Plans are coming soon.'**
  String get aiProFeatureBody;

  /// No description provided for @aiMaybeLater.
  ///
  /// In en, this message translates to:
  /// **'Maybe Later'**
  String get aiMaybeLater;

  /// No description provided for @aiUpgradeNow.
  ///
  /// In en, this message translates to:
  /// **'Upgrade Now ⚡'**
  String get aiUpgradeNow;

  /// No description provided for @aiActionViewFallback.
  ///
  /// In en, this message translates to:
  /// **'View'**
  String get aiActionViewFallback;

  /// No description provided for @walletLoadingWallet.
  ///
  /// In en, this message translates to:
  /// **'Loading wallet...'**
  String get walletLoadingWallet;

  /// No description provided for @walletAccountUsage.
  ///
  /// In en, this message translates to:
  /// **'Account Usage'**
  String get walletAccountUsage;

  /// No description provided for @walletLoadingUsage.
  ///
  /// In en, this message translates to:
  /// **'Loading usage...'**
  String get walletLoadingUsage;

  /// No description provided for @walletSlotsUsedUnlimited.
  ///
  /// In en, this message translates to:
  /// **'{count} listings · no limit on your plan'**
  String walletSlotsUsedUnlimited(int count);

  /// No description provided for @walletSlotsUsedLimited.
  ///
  /// In en, this message translates to:
  /// **'{count} of {limit} listings used (drafts count too)'**
  String walletSlotsUsedLimited(int count, int limit);

  /// No description provided for @walletRenewsInDays.
  ///
  /// In en, this message translates to:
  /// **'Renews in {days} days'**
  String walletRenewsInDays(int days);

  /// No description provided for @walletUpgradePlan.
  ///
  /// In en, this message translates to:
  /// **'Upgrade Plan'**
  String get walletUpgradePlan;

  /// No description provided for @trialBannerTitle.
  ///
  /// In en, this message translates to:
  /// **'Launch gift: Helper Plus is free'**
  String get trialBannerTitle;

  /// No description provided for @trialBannerSubtitle.
  ///
  /// In en, this message translates to:
  /// **'{days} days left • Ends {date}'**
  String trialBannerSubtitle(int days, String date);

  /// No description provided for @trialPerkServices.
  ///
  /// In en, this message translates to:
  /// **'✔ 3 Services'**
  String get trialPerkServices;

  /// No description provided for @trialPerkCommission.
  ///
  /// In en, this message translates to:
  /// **'✔ 0% commission at launch'**
  String get trialPerkCommission;

  /// No description provided for @trialPerkAI.
  ///
  /// In en, this message translates to:
  /// **'✔ Pro AI'**
  String get trialPerkAI;

  /// No description provided for @subscriptionPlansTitle.
  ///
  /// In en, this message translates to:
  /// **'Subscription Plans'**
  String get subscriptionPlansTitle;

  /// No description provided for @subscriptionGoPremium.
  ///
  /// In en, this message translates to:
  /// **'Go Premium'**
  String get subscriptionGoPremium;

  /// No description provided for @subscriptionGoPremiumSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Unlock more services, more communities, and faster growth.'**
  String get subscriptionGoPremiumSubtitle;

  /// No description provided for @subscriptionPopular.
  ///
  /// In en, this message translates to:
  /// **'Popular'**
  String get subscriptionPopular;

  /// No description provided for @subscriptionCurrentPlan.
  ///
  /// In en, this message translates to:
  /// **'Current Plan'**
  String get subscriptionCurrentPlan;

  /// No description provided for @subscriptionFreePlan.
  ///
  /// In en, this message translates to:
  /// **'Free Plan'**
  String get subscriptionFreePlan;

  /// No description provided for @subscriptionPerMonth.
  ///
  /// In en, this message translates to:
  /// **'{price}/mo'**
  String subscriptionPerMonth(String price);

  /// No description provided for @subscriptionActiveUntil.
  ///
  /// In en, this message translates to:
  /// **'Subscription active until {date}'**
  String subscriptionActiveUntil(String date);

  /// No description provided for @subscriptionInsufficientFundsTitle.
  ///
  /// In en, this message translates to:
  /// **'Insufficient Funds'**
  String get subscriptionInsufficientFundsTitle;

  /// No description provided for @subscriptionInsufficientFundsBody.
  ///
  /// In en, this message translates to:
  /// **'Your wallet balance is too low for this purchase. Add money to continue.'**
  String get subscriptionInsufficientFundsBody;

  /// No description provided for @subscriptionCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get subscriptionCancel;

  /// No description provided for @subscriptionAddMoney.
  ///
  /// In en, this message translates to:
  /// **'Add Money'**
  String get subscriptionAddMoney;

  /// No description provided for @planNameFree.
  ///
  /// In en, this message translates to:
  /// **'Free'**
  String get planNameFree;

  /// No description provided for @planNamePlus.
  ///
  /// In en, this message translates to:
  /// **'Plus'**
  String get planNamePlus;

  /// No description provided for @planNamePro.
  ///
  /// In en, this message translates to:
  /// **'Pro'**
  String get planNamePro;

  /// No description provided for @planNameBusiness.
  ///
  /// In en, this message translates to:
  /// **'Business'**
  String get planNameBusiness;

  /// No description provided for @planFreeFeature1.
  ///
  /// In en, this message translates to:
  /// **'1 service'**
  String get planFreeFeature1;

  /// No description provided for @planFreeFeature2.
  ///
  /// In en, this message translates to:
  /// **'Max 1 community'**
  String get planFreeFeature2;

  /// No description provided for @planFreeFeature3.
  ///
  /// In en, this message translates to:
  /// **'Basic visibility'**
  String get planFreeFeature3;

  /// No description provided for @planPlusFeature1.
  ///
  /// In en, this message translates to:
  /// **'1 service'**
  String get planPlusFeature1;

  /// No description provided for @planPlusFeature2.
  ///
  /// In en, this message translates to:
  /// **'Max 3 communities'**
  String get planPlusFeature2;

  /// No description provided for @planPlusFeature3.
  ///
  /// In en, this message translates to:
  /// **'Priority listing boost ready'**
  String get planPlusFeature3;

  /// No description provided for @planProFeature1.
  ///
  /// In en, this message translates to:
  /// **'3 services'**
  String get planProFeature1;

  /// No description provided for @planProFeature2.
  ///
  /// In en, this message translates to:
  /// **'Max 5 communities'**
  String get planProFeature2;

  /// No description provided for @planProFeature3.
  ///
  /// In en, this message translates to:
  /// **'Best for growing providers'**
  String get planProFeature3;

  /// No description provided for @planBusinessFeature1.
  ///
  /// In en, this message translates to:
  /// **'Unlimited services'**
  String get planBusinessFeature1;

  /// No description provided for @planBusinessFeature2.
  ///
  /// In en, this message translates to:
  /// **'Unlimited communities'**
  String get planBusinessFeature2;

  /// No description provided for @planBusinessFeature3.
  ///
  /// In en, this message translates to:
  /// **'Top-tier monetization access'**
  String get planBusinessFeature3;

  /// No description provided for @errNoInternet.
  ///
  /// In en, this message translates to:
  /// **'No internet connection. Check your network and try again.'**
  String get errNoInternet;

  /// No description provided for @errTimeout.
  ///
  /// In en, this message translates to:
  /// **'That took too long. Please try again.'**
  String get errTimeout;

  /// No description provided for @errWrongCredentials.
  ///
  /// In en, this message translates to:
  /// **'Wrong email or password. Please try again.'**
  String get errWrongCredentials;

  /// No description provided for @errEmailTaken.
  ///
  /// In en, this message translates to:
  /// **'This email is already registered. Try signing in instead.'**
  String get errEmailTaken;

  /// No description provided for @errUserNotFound.
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t find an account with that email.'**
  String get errUserNotFound;

  /// No description provided for @errInvalidEmail.
  ///
  /// In en, this message translates to:
  /// **'Please enter a valid email address.'**
  String get errInvalidEmail;

  /// No description provided for @errWeakPassword.
  ///
  /// In en, this message translates to:
  /// **'Your password is too weak. Try something longer.'**
  String get errWeakPassword;

  /// No description provided for @errSessionExpired.
  ///
  /// In en, this message translates to:
  /// **'Your session expired. Please sign in again.'**
  String get errSessionExpired;

  /// No description provided for @errInvalidCode.
  ///
  /// In en, this message translates to:
  /// **'That code is invalid or expired. Please request a new one.'**
  String get errInvalidCode;

  /// No description provided for @errInsufficientFunds.
  ///
  /// In en, this message translates to:
  /// **'Not enough money in your wallet. Top up and try again.'**
  String get errInsufficientFunds;

  /// No description provided for @errBlocked.
  ///
  /// In en, this message translates to:
  /// **'You can\'t contact this person.'**
  String get errBlocked;

  /// No description provided for @errSlotTaken.
  ///
  /// In en, this message translates to:
  /// **'This time has just been taken. Please choose another time.'**
  String get errSlotTaken;

  /// No description provided for @bookPickTimeFirst.
  ///
  /// In en, this message translates to:
  /// **'Choose a time first, then continue.'**
  String get bookPickTimeFirst;

  /// No description provided for @errServer.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong on our side. Please try again shortly.'**
  String get errServer;

  /// No description provided for @errGeneric.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong. Please try again.'**
  String get errGeneric;

  /// No description provided for @confirmationSent.
  ///
  /// In en, this message translates to:
  /// **'Confirmation sent!'**
  String get confirmationSent;

  /// No description provided for @disputeSubmitted.
  ///
  /// In en, this message translates to:
  /// **'Dispute submitted. Our team will review it.'**
  String get disputeSubmitted;

  /// No description provided for @actionDone.
  ///
  /// In en, this message translates to:
  /// **'Done!'**
  String get actionDone;

  /// No description provided for @signupPasswordTitle.
  ///
  /// In en, this message translates to:
  /// **'Choose a password'**
  String get signupPasswordTitle;

  /// No description provided for @signupPasswordSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Pick something secure — at least 6 characters'**
  String get signupPasswordSubtitle;

  /// No description provided for @errorConfirmPassword.
  ///
  /// In en, this message translates to:
  /// **'Please confirm your password.'**
  String get errorConfirmPassword;

  /// No description provided for @signupAgreePrefix.
  ///
  /// In en, this message translates to:
  /// **'By creating an account you agree to our'**
  String get signupAgreePrefix;

  /// No description provided for @signupAgreeAnd.
  ///
  /// In en, this message translates to:
  /// **'and'**
  String get signupAgreeAnd;

  /// No description provided for @blockedUsersTitle.
  ///
  /// In en, this message translates to:
  /// **'Blocked users'**
  String get blockedUsersTitle;

  /// No description provided for @blockedUsersSubtitle.
  ///
  /// In en, this message translates to:
  /// **'People whose posts you\'ve hidden'**
  String get blockedUsersSubtitle;

  /// No description provided for @blockedUsersEmpty.
  ///
  /// In en, this message translates to:
  /// **'You haven\'t blocked anyone'**
  String get blockedUsersEmpty;

  /// No description provided for @blockedUsersEmptySub.
  ///
  /// In en, this message translates to:
  /// **'When you block someone from a post, they\'ll show up here.'**
  String get blockedUsersEmptySub;

  /// No description provided for @blockedUserFallbackName.
  ///
  /// In en, this message translates to:
  /// **'LifeKit user'**
  String get blockedUserFallbackName;

  /// No description provided for @unblock.
  ///
  /// In en, this message translates to:
  /// **'Unblock'**
  String get unblock;

  /// No description provided for @userUnblocked.
  ///
  /// In en, this message translates to:
  /// **'{name} unblocked'**
  String userUnblocked(String name);

  /// No description provided for @trackTitle.
  ///
  /// In en, this message translates to:
  /// **'Booking details'**
  String get trackTitle;

  /// No description provided for @trackStepRequested.
  ///
  /// In en, this message translates to:
  /// **'Requested'**
  String get trackStepRequested;

  /// No description provided for @trackStepRequestedSub.
  ///
  /// In en, this message translates to:
  /// **'Booking request sent'**
  String get trackStepRequestedSub;

  /// No description provided for @trackStepConfirmed.
  ///
  /// In en, this message translates to:
  /// **'Accepted'**
  String get trackStepConfirmed;

  /// No description provided for @trackStepConfirmedSub.
  ///
  /// In en, this message translates to:
  /// **'The provider accepted the booking'**
  String get trackStepConfirmedSub;

  /// No description provided for @trackWaitingForYou.
  ///
  /// In en, this message translates to:
  /// **'Waiting for you to accept'**
  String get trackWaitingForYou;

  /// No description provided for @trackStepConfirmedPending.
  ///
  /// In en, this message translates to:
  /// **'Waiting for the provider to accept'**
  String get trackStepConfirmedPending;

  /// No description provided for @trackStepServiceDay.
  ///
  /// In en, this message translates to:
  /// **'Service day'**
  String get trackStepServiceDay;

  /// No description provided for @trackStepBothConfirm.
  ///
  /// In en, this message translates to:
  /// **'Both confirm'**
  String get trackStepBothConfirm;

  /// No description provided for @trackStepBothConfirmDone.
  ///
  /// In en, this message translates to:
  /// **'Both sides confirmed'**
  String get trackStepBothConfirmDone;

  /// No description provided for @trackStepWaitingYou.
  ///
  /// In en, this message translates to:
  /// **'Waiting for your confirmation'**
  String get trackStepWaitingYou;

  /// No description provided for @trackStepWaitingOther.
  ///
  /// In en, this message translates to:
  /// **'Waiting for {name}'**
  String trackStepWaitingOther(String name);

  /// No description provided for @trackStepPaidOut.
  ///
  /// In en, this message translates to:
  /// **'Paid out'**
  String get trackStepPaidOut;

  /// No description provided for @trackStepPaidOutSub.
  ///
  /// In en, this message translates to:
  /// **'Funds released to the provider'**
  String get trackStepPaidOutSub;

  /// No description provided for @trackStepSwapDone.
  ///
  /// In en, this message translates to:
  /// **'Swap complete'**
  String get trackStepSwapDone;

  /// No description provided for @trackStepSwapDoneSub.
  ///
  /// In en, this message translates to:
  /// **'Both skills exchanged'**
  String get trackStepSwapDoneSub;

  /// No description provided for @trackHdrRequestedTitle.
  ///
  /// In en, this message translates to:
  /// **'Waiting for the provider'**
  String get trackHdrRequestedTitle;

  /// No description provided for @trackHdrRequestedSub.
  ///
  /// In en, this message translates to:
  /// **'They\'ll accept or decline your request soon. Your money is safely on hold.'**
  String get trackHdrRequestedSub;

  /// No description provided for @trackHdrNewRequestTitle.
  ///
  /// In en, this message translates to:
  /// **'New booking request'**
  String get trackHdrNewRequestTitle;

  /// No description provided for @trackHdrNewRequestSub.
  ///
  /// In en, this message translates to:
  /// **'Accept or decline it below.'**
  String get trackHdrNewRequestSub;

  /// No description provided for @trackHdrUpcomingTitle.
  ///
  /// In en, this message translates to:
  /// **'Coming up'**
  String get trackHdrUpcomingTitle;

  /// No description provided for @trackHdrUpcomingSub.
  ///
  /// In en, this message translates to:
  /// **'Everything is set for the service day.'**
  String get trackHdrUpcomingSub;

  /// No description provided for @trackHdrActionTitle.
  ///
  /// In en, this message translates to:
  /// **'Your confirmation is needed'**
  String get trackHdrActionTitle;

  /// No description provided for @trackHdrActionClientSub.
  ///
  /// In en, this message translates to:
  /// **'Confirm once you\'ve received the service so funds can be released.'**
  String get trackHdrActionClientSub;

  /// No description provided for @trackHdrActionProviderSub.
  ///
  /// In en, this message translates to:
  /// **'Mark the job done once you\'ve finished.'**
  String get trackHdrActionProviderSub;

  /// No description provided for @trackHdrWaitingTitle.
  ///
  /// In en, this message translates to:
  /// **'Waiting for {name}'**
  String trackHdrWaitingTitle(String name);

  /// No description provided for @trackHdrWaitingSub.
  ///
  /// In en, this message translates to:
  /// **'You\'ve confirmed — we\'ll let you know when they do.'**
  String get trackHdrWaitingSub;

  /// No description provided for @trackHdrCompletedTitle.
  ///
  /// In en, this message translates to:
  /// **'All done!'**
  String get trackHdrCompletedTitle;

  /// No description provided for @trackHdrCompletedSub.
  ///
  /// In en, this message translates to:
  /// **'Funds have been released. Thanks for using LifeKit.'**
  String get trackHdrCompletedSub;

  /// No description provided for @trackHdrSwapCompletedSub.
  ///
  /// In en, this message translates to:
  /// **'Your skill swap is complete.'**
  String get trackHdrSwapCompletedSub;

  /// No description provided for @trackHdrOverdueTitle.
  ///
  /// In en, this message translates to:
  /// **'Past its scheduled time'**
  String get trackHdrOverdueTitle;

  /// No description provided for @trackHdrOverdueSub.
  ///
  /// In en, this message translates to:
  /// **'Please confirm the service was completed, or report an issue to keep the funds on hold.'**
  String get trackHdrOverdueSub;

  /// No description provided for @trackHdrDisputedTitle.
  ///
  /// In en, this message translates to:
  /// **'Under review'**
  String get trackHdrDisputedTitle;

  /// No description provided for @trackHdrDisputedSub.
  ///
  /// In en, this message translates to:
  /// **'Our team is reviewing this dispute. Funds stay on hold until it\'s resolved.'**
  String get trackHdrDisputedSub;

  /// No description provided for @trackHdrCancelledTitle.
  ///
  /// In en, this message translates to:
  /// **'Cancelled'**
  String get trackHdrCancelledTitle;

  /// No description provided for @trackHdrCancelledSub.
  ///
  /// In en, this message translates to:
  /// **'This booking was cancelled. Any held funds were returned to the wallet.'**
  String get trackHdrCancelledSub;

  /// No description provided for @trackInDays.
  ///
  /// In en, this message translates to:
  /// **'in {d}d {h}h'**
  String trackInDays(int d, int h);

  /// No description provided for @trackInHours.
  ///
  /// In en, this message translates to:
  /// **'in {h}h {m}m'**
  String trackInHours(int h, int m);

  /// No description provided for @trackInMinutes.
  ///
  /// In en, this message translates to:
  /// **'in {m} min'**
  String trackInMinutes(int m);

  /// No description provided for @trackEscrowTitle.
  ///
  /// In en, this message translates to:
  /// **'Action required'**
  String get trackEscrowTitle;

  /// No description provided for @trackEscrowBody.
  ///
  /// In en, this message translates to:
  /// **'The provider marked this job as done. If you don\'t confirm or report an issue, funds are released automatically in 48 hours.'**
  String get trackEscrowBody;

  /// No description provided for @trackMarkReceived.
  ///
  /// In en, this message translates to:
  /// **'Mark service received'**
  String get trackMarkReceived;

  /// No description provided for @trackMarkDone.
  ///
  /// In en, this message translates to:
  /// **'Mark job done'**
  String get trackMarkDone;

  /// No description provided for @trackYouConfirmed.
  ///
  /// In en, this message translates to:
  /// **'You confirmed. Waiting for {name}…'**
  String trackYouConfirmed(String name);

  /// No description provided for @trackSwapInfo.
  ///
  /// In en, this message translates to:
  /// **'This is a skill swap — confirming marks it as successful.'**
  String get trackSwapInfo;

  /// No description provided for @trackEscrowInfo.
  ///
  /// In en, this message translates to:
  /// **'Funds stay safely on hold until both of you confirm.'**
  String get trackEscrowInfo;

  /// No description provided for @trackReportIssue.
  ///
  /// In en, this message translates to:
  /// **'Report an issue'**
  String get trackReportIssue;

  /// No description provided for @trackRateProvider.
  ///
  /// In en, this message translates to:
  /// **'Rate the provider'**
  String get trackRateProvider;

  /// No description provided for @trackRateClient.
  ///
  /// In en, this message translates to:
  /// **'Rate the client'**
  String get trackRateClient;

  /// No description provided for @trackScheduled.
  ///
  /// In en, this message translates to:
  /// **'Scheduled'**
  String get trackScheduled;

  /// No description provided for @trackAmount.
  ///
  /// In en, this message translates to:
  /// **'Amount'**
  String get trackAmount;

  /// No description provided for @trackWith.
  ///
  /// In en, this message translates to:
  /// **'With'**
  String get trackWith;

  /// No description provided for @trackSkillSwap.
  ///
  /// In en, this message translates to:
  /// **'Skill swap'**
  String get trackSkillSwap;

  /// No description provided for @trackFallbackProvider.
  ///
  /// In en, this message translates to:
  /// **'the provider'**
  String get trackFallbackProvider;

  /// No description provided for @trackFallbackClient.
  ///
  /// In en, this message translates to:
  /// **'the client'**
  String get trackFallbackClient;

  /// No description provided for @bookingsFilterAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get bookingsFilterAll;

  /// No description provided for @bookingsFilterEmpty.
  ///
  /// In en, this message translates to:
  /// **'Nothing here right now.'**
  String get bookingsFilterEmpty;

  /// No description provided for @bookingSuccessSub.
  ///
  /// In en, this message translates to:
  /// **'Your request is with the provider. You\'ll get a notification as soon as they accept.'**
  String get bookingSuccessSub;

  /// No description provided for @viewMyBookings.
  ///
  /// In en, this message translates to:
  /// **'View my bookings'**
  String get viewMyBookings;

  /// No description provided for @backToHome.
  ///
  /// In en, this message translates to:
  /// **'Back to home'**
  String get backToHome;

  /// No description provided for @obTitle1.
  ///
  /// In en, this message translates to:
  /// **'Offer your skills.\nEarn on your terms.'**
  String get obTitle1;

  /// No description provided for @obDesc1.
  ///
  /// In en, this message translates to:
  /// **'Turn your talent into income by offering your services to a community that values what you do.'**
  String get obDesc1;

  /// No description provided for @obTitle2.
  ///
  /// In en, this message translates to:
  /// **'Build a profile\npeople trust'**
  String get obTitle2;

  /// No description provided for @obDesc2.
  ///
  /// In en, this message translates to:
  /// **'Showcase your work and collect reviews, so clients book you with confidence.'**
  String get obDesc2;

  /// No description provided for @obTitle3.
  ///
  /// In en, this message translates to:
  /// **'Book trusted services,\nanytime, anywhere'**
  String get obTitle3;

  /// No description provided for @obDesc3.
  ///
  /// In en, this message translates to:
  /// **'From beauty to home repairs, wellness and personal care — reliable help near you, all in one app.'**
  String get obDesc3;

  /// No description provided for @obTitle4.
  ///
  /// In en, this message translates to:
  /// **'Where community\nmeets opportunity'**
  String get obTitle4;

  /// No description provided for @obDesc4.
  ///
  /// In en, this message translates to:
  /// **'Connect, swap skills and grow with people who get you.'**
  String get obDesc4;

  /// No description provided for @obHaveAccount.
  ///
  /// In en, this message translates to:
  /// **'I already have an account'**
  String get obHaveAccount;

  /// No description provided for @authNameHint.
  ///
  /// In en, this message translates to:
  /// **'Please include your last name too'**
  String get authNameHint;

  /// No description provided for @authNameBoth.
  ///
  /// In en, this message translates to:
  /// **'Please enter both your first and last name.'**
  String get authNameBoth;

  /// No description provided for @authStepOf.
  ///
  /// In en, this message translates to:
  /// **'Step {current} of {total}'**
  String authStepOf(int current, int total);

  /// No description provided for @authPwWeak.
  ///
  /// In en, this message translates to:
  /// **'Weak'**
  String get authPwWeak;

  /// No description provided for @authPwFair.
  ///
  /// In en, this message translates to:
  /// **'Fair'**
  String get authPwFair;

  /// No description provided for @authPwGood.
  ///
  /// In en, this message translates to:
  /// **'Good'**
  String get authPwGood;

  /// No description provided for @authPwStrong.
  ///
  /// In en, this message translates to:
  /// **'Strong'**
  String get authPwStrong;

  /// No description provided for @authPwTip.
  ///
  /// In en, this message translates to:
  /// **'Mix letters, numbers and a symbol for a stronger password.'**
  String get authPwTip;

  /// No description provided for @authVerifyTitle.
  ///
  /// In en, this message translates to:
  /// **'Verify your email'**
  String get authVerifyTitle;

  /// No description provided for @authVerifySub.
  ///
  /// In en, this message translates to:
  /// **'Enter the 6-digit code we sent to {email}'**
  String authVerifySub(String email);

  /// No description provided for @authResend.
  ///
  /// In en, this message translates to:
  /// **'Didn\'t get a code? Resend'**
  String get authResend;

  /// No description provided for @authResendIn.
  ///
  /// In en, this message translates to:
  /// **'Resend code in {seconds}s'**
  String authResendIn(int seconds);

  /// No description provided for @authCodeSent.
  ///
  /// In en, this message translates to:
  /// **'New code sent! Check your inbox.'**
  String get authCodeSent;

  /// No description provided for @authResendFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t resend the code. Please try again.'**
  String get authResendFailed;

  /// No description provided for @authCheckSpam.
  ///
  /// In en, this message translates to:
  /// **'Can\'t find it? Check your spam folder.'**
  String get authCheckSpam;

  /// No description provided for @authAlmostTitle.
  ///
  /// In en, this message translates to:
  /// **'Almost done!'**
  String get authAlmostTitle;

  /// No description provided for @authAlmostSub.
  ///
  /// In en, this message translates to:
  /// **'Add a profile picture — you can always do this later'**
  String get authAlmostSub;

  /// No description provided for @authAddPhoto.
  ///
  /// In en, this message translates to:
  /// **'Add a photo'**
  String get authAddPhoto;

  /// No description provided for @authChangePhoto.
  ///
  /// In en, this message translates to:
  /// **'Change photo'**
  String get authChangePhoto;

  /// No description provided for @authSkipForNow.
  ///
  /// In en, this message translates to:
  /// **'Skip for now'**
  String get authSkipForNow;

  /// No description provided for @authWelcomeAboard.
  ///
  /// In en, this message translates to:
  /// **'You\'re all set! Welcome to LifeKit 🎉'**
  String get authWelcomeAboard;

  /// No description provided for @authPhotoSkipped.
  ///
  /// In en, this message translates to:
  /// **'Profile picture skipped — you can add it later.'**
  String get authPhotoSkipped;

  /// No description provided for @authSocialFailed.
  ///
  /// In en, this message translates to:
  /// **'Sign-in failed. Please try again.'**
  String get authSocialFailed;

  /// No description provided for @aiNewChat.
  ///
  /// In en, this message translates to:
  /// **'New chat'**
  String get aiNewChat;

  /// No description provided for @aiTryAsking.
  ///
  /// In en, this message translates to:
  /// **'Try asking'**
  String get aiTryAsking;

  /// No description provided for @aiSuggest1.
  ///
  /// In en, this message translates to:
  /// **'Find me a cleaner this weekend'**
  String get aiSuggest1;

  /// No description provided for @aiSuggest2.
  ///
  /// In en, this message translates to:
  /// **'How can I earn with my skills?'**
  String get aiSuggest2;

  /// No description provided for @aiSuggest3.
  ///
  /// In en, this message translates to:
  /// **'How do skill swaps work?'**
  String get aiSuggest3;

  /// No description provided for @aiSuggest4.
  ///
  /// In en, this message translates to:
  /// **'Which communities should I join?'**
  String get aiSuggest4;

  /// No description provided for @aiTapRetry.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t send. Tap to retry'**
  String get aiTapRetry;

  /// No description provided for @aiCopied.
  ///
  /// In en, this message translates to:
  /// **'Copied'**
  String get aiCopied;

  /// No description provided for @aiFreeBanner.
  ///
  /// In en, this message translates to:
  /// **'Gracy is part of LifeKit Plus. See what\'s included.'**
  String get aiFreeBanner;

  /// No description provided for @aiSeePlans.
  ///
  /// In en, this message translates to:
  /// **'See plans'**
  String get aiSeePlans;

  /// No description provided for @aiCardService.
  ///
  /// In en, this message translates to:
  /// **'Service'**
  String get aiCardService;

  /// No description provided for @aiCardCommunity.
  ///
  /// In en, this message translates to:
  /// **'Community'**
  String get aiCardCommunity;

  /// No description provided for @aiCardEvent.
  ///
  /// In en, this message translates to:
  /// **'Event'**
  String get aiCardEvent;

  /// No description provided for @aiNewChatConfirm.
  ///
  /// In en, this message translates to:
  /// **'Start a new chat? This clears the current conversation.'**
  String get aiNewChatConfirm;

  /// No description provided for @aiObTitle.
  ///
  /// In en, this message translates to:
  /// **'AI setup guide'**
  String get aiObTitle;

  /// No description provided for @aiObAnalyzing.
  ///
  /// In en, this message translates to:
  /// **'Gracy is building your plan…'**
  String get aiObAnalyzing;

  /// No description provided for @aiObHeroTitle.
  ///
  /// In en, this message translates to:
  /// **'Let AI guide your\nLifeKit journey'**
  String get aiObHeroTitle;

  /// No description provided for @aiObHeroSub.
  ///
  /// In en, this message translates to:
  /// **'Get a personalised 7-day success plan in seconds.'**
  String get aiObHeroSub;

  /// No description provided for @aiObGoals.
  ///
  /// In en, this message translates to:
  /// **'Your goals'**
  String get aiObGoals;

  /// No description provided for @aiObGoalsHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Earn extra income on weekends'**
  String get aiObGoalsHint;

  /// No description provided for @aiObSkills.
  ///
  /// In en, this message translates to:
  /// **'Your skills'**
  String get aiObSkills;

  /// No description provided for @aiObSkillsHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Cooking, tutoring maths'**
  String get aiObSkillsHint;

  /// No description provided for @aiObInterests.
  ///
  /// In en, this message translates to:
  /// **'Your interests'**
  String get aiObInterests;

  /// No description provided for @aiObInterestsHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Music, fitness, meeting people'**
  String get aiObInterestsHint;

  /// No description provided for @aiObGenerate.
  ///
  /// In en, this message translates to:
  /// **'Generate my 7-day plan'**
  String get aiObGenerate;

  /// No description provided for @aiObFillAll.
  ///
  /// In en, this message translates to:
  /// **'Please fill in all three fields.'**
  String get aiObFillAll;

  /// No description provided for @aiObPlanTitle.
  ///
  /// In en, this message translates to:
  /// **'Your personalised\n7-day plan'**
  String get aiObPlanTitle;

  /// No description provided for @aiObPlanSub.
  ///
  /// In en, this message translates to:
  /// **'Follow these steps to hit the ground running!'**
  String get aiObPlanSub;

  /// No description provided for @aiObFinish.
  ///
  /// In en, this message translates to:
  /// **'Finish & go to home'**
  String get aiObFinish;

  /// No description provided for @aiObDay.
  ///
  /// In en, this message translates to:
  /// **'Day {day}'**
  String aiObDay(int day);

  /// No description provided for @aiObTakeAction.
  ///
  /// In en, this message translates to:
  /// **'Take action'**
  String get aiObTakeAction;

  /// No description provided for @aiAutofillDone.
  ///
  /// In en, this message translates to:
  /// **'✨ AI filled in your service! Now pick a category and add photos.'**
  String get aiAutofillDone;

  /// No description provided for @planDayOf.
  ///
  /// In en, this message translates to:
  /// **'Day {day} of {total}'**
  String planDayOf(int day, int total);

  /// No description provided for @planDoIt.
  ///
  /// In en, this message translates to:
  /// **'Do it'**
  String get planDoIt;

  /// No description provided for @planUndo.
  ///
  /// In en, this message translates to:
  /// **'Mark not done'**
  String get planUndo;

  /// No description provided for @planCaughtUp.
  ///
  /// In en, this message translates to:
  /// **'All caught up! Your next task unlocks tomorrow.'**
  String get planCaughtUp;

  /// No description provided for @planProgress.
  ///
  /// In en, this message translates to:
  /// **'{done}/{total} done'**
  String planProgress(int done, int total);

  /// No description provided for @planCompleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Plan complete! 🎉'**
  String get planCompleteTitle;

  /// No description provided for @planCompleteBody.
  ///
  /// In en, this message translates to:
  /// **'You finished all 7 days of your LifeKit plan. What a start!'**
  String get planCompleteBody;

  /// No description provided for @planSheetTitle.
  ///
  /// In en, this message translates to:
  /// **'Your 7-day plan'**
  String get planSheetTitle;

  /// No description provided for @planToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get planToday;

  /// No description provided for @planDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get planDone;

  /// No description provided for @planLocked.
  ///
  /// In en, this message translates to:
  /// **'Locked'**
  String get planLocked;

  /// No description provided for @planCatchUp.
  ///
  /// In en, this message translates to:
  /// **'Catch up'**
  String get planCatchUp;

  /// No description provided for @planViewAll.
  ///
  /// In en, this message translates to:
  /// **'View plan'**
  String get planViewAll;

  /// No description provided for @planDayDoneToast.
  ///
  /// In en, this message translates to:
  /// **'Day {day} done — nice work!'**
  String planDayDoneToast(int day);

  /// No description provided for @msgReceiptDownloaded.
  ///
  /// In en, this message translates to:
  /// **'Receipt saved to your files'**
  String get msgReceiptDownloaded;

  /// No description provided for @msgEnterReason.
  ///
  /// In en, this message translates to:
  /// **'Please enter a reason.'**
  String get msgEnterReason;

  /// No description provided for @msgPostReported.
  ///
  /// In en, this message translates to:
  /// **'Post reported. Thank you.'**
  String get msgPostReported;

  /// No description provided for @msgServiceUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Service details unavailable.'**
  String get msgServiceUnavailable;

  /// No description provided for @reportScam.
  ///
  /// In en, this message translates to:
  /// **'Scam or fraud'**
  String get reportScam;

  /// No description provided for @reportHarassment.
  ///
  /// In en, this message translates to:
  /// **'Harassment'**
  String get reportHarassment;

  /// No description provided for @reportInappropriate.
  ///
  /// In en, this message translates to:
  /// **'Inappropriate content'**
  String get reportInappropriate;

  /// No description provided for @reportOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get reportOther;

  /// No description provided for @placesNearby.
  ///
  /// In en, this message translates to:
  /// **'Nearby'**
  String get placesNearby;

  /// No description provided for @placesPopular.
  ///
  /// In en, this message translates to:
  /// **'Highlights'**
  String get placesPopular;

  /// No description provided for @msgProfileUpdated.
  ///
  /// In en, this message translates to:
  /// **'Profile updated!'**
  String get msgProfileUpdated;

  /// No description provided for @msgProfileLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load your profile'**
  String get msgProfileLoadFailed;

  /// No description provided for @msgLinkCopied.
  ///
  /// In en, this message translates to:
  /// **'Link copied!'**
  String get msgLinkCopied;

  /// No description provided for @shareScanToConnect.
  ///
  /// In en, this message translates to:
  /// **'Scan to connect with this user on LifeKit'**
  String get shareScanToConnect;

  /// No description provided for @msgServiceDeleted.
  ///
  /// In en, this message translates to:
  /// **'Service deleted.'**
  String get msgServiceDeleted;

  /// No description provided for @msgBoostActivated.
  ///
  /// In en, this message translates to:
  /// **'Boost activated!'**
  String get msgBoostActivated;

  /// No description provided for @msgFoundInParent.
  ///
  /// In en, this message translates to:
  /// **'Found in “{parent}”. Opening…'**
  String msgFoundInParent(String parent);

  /// No description provided for @msgRequestSent.
  ///
  /// In en, this message translates to:
  /// **'Request sent!'**
  String get msgRequestSent;

  /// No description provided for @msgReviewSubmitted.
  ///
  /// In en, this message translates to:
  /// **'Review submitted — thank you!'**
  String get msgReviewSubmitted;

  /// No description provided for @sortTopRated.
  ///
  /// In en, this message translates to:
  /// **'Top rated'**
  String get sortTopRated;

  /// No description provided for @sortPriceLowHigh.
  ///
  /// In en, this message translates to:
  /// **'Price: low to high'**
  String get sortPriceLowHigh;

  /// No description provided for @msgNoServicesFound.
  ///
  /// In en, this message translates to:
  /// **'No services found.'**
  String get msgNoServicesFound;

  /// No description provided for @msgProposalFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t write a proposal. Please try again.'**
  String get msgProposalFailed;

  /// No description provided for @msgEnterAmount.
  ///
  /// In en, this message translates to:
  /// **'Please enter an amount'**
  String get msgEnterAmount;

  /// No description provided for @msgMinDeposit.
  ///
  /// In en, this message translates to:
  /// **'The minimum deposit is \$5'**
  String get msgMinDeposit;

  /// No description provided for @msgWalletFunded.
  ///
  /// In en, this message translates to:
  /// **'Wallet funded successfully!'**
  String get msgWalletFunded;

  /// No description provided for @shareProviderText.
  ///
  /// In en, this message translates to:
  /// **'Check out {name} on LifeKit — book trusted local services or swap skills: {link}'**
  String shareProviderText(String name, String link);

  /// No description provided for @shareProviderSubject.
  ///
  /// In en, this message translates to:
  /// **'{name} on LifeKit'**
  String shareProviderSubject(String name);

  /// No description provided for @chatTypeMessage.
  ///
  /// In en, this message translates to:
  /// **'Type your message...'**
  String get chatTypeMessage;

  /// No description provided for @txAiMatchScore.
  ///
  /// In en, this message translates to:
  /// **'AI Match Score: '**
  String get txAiMatchScore;

  /// No description provided for @txAiPitchGenerator.
  ///
  /// In en, this message translates to:
  /// **'AI Pitch Generator'**
  String get txAiPitchGenerator;

  /// No description provided for @txAiIsAnalysingYourProfile.
  ///
  /// In en, this message translates to:
  /// **'AI is analysing your profile...'**
  String get txAiIsAnalysingYourProfile;

  /// No description provided for @txAiRanksTheBestSwapPartners.
  ///
  /// In en, this message translates to:
  /// **'AI ranks the best swap partners for your skills'**
  String get txAiRanksTheBestSwapPartners;

  /// No description provided for @txAiPoweredSuggestions.
  ///
  /// In en, this message translates to:
  /// **'AI-Powered Suggestions'**
  String get txAiPoweredSuggestions;

  /// No description provided for @txAboutThisEvent.
  ///
  /// In en, this message translates to:
  /// **'About This Event'**
  String get txAboutThisEvent;

  /// No description provided for @txAccept.
  ///
  /// In en, this message translates to:
  /// **'Accept ✓'**
  String get txAccept;

  /// No description provided for @txActionNotAllowed.
  ///
  /// In en, this message translates to:
  /// **'Action not allowed'**
  String get txActionNotAllowed;

  /// No description provided for @txAddGroupCover.
  ///
  /// In en, this message translates to:
  /// **'Add Group Cover'**
  String get txAddGroupCover;

  /// No description provided for @txAddOption.
  ///
  /// In en, this message translates to:
  /// **'Add Option'**
  String get txAddOption;

  /// No description provided for @txAddPhoto.
  ///
  /// In en, this message translates to:
  /// **'Add Photo'**
  String get txAddPhoto;

  /// No description provided for @txAddServiceOption.
  ///
  /// In en, this message translates to:
  /// **'Add Service Option'**
  String get txAddServiceOption;

  /// No description provided for @txAddServicePhotos.
  ///
  /// In en, this message translates to:
  /// **'Add Service Photos'**
  String get txAddServicePhotos;

  /// No description provided for @txAddMore.
  ///
  /// In en, this message translates to:
  /// **'Add more'**
  String get txAddMore;

  /// No description provided for @txAdmin.
  ///
  /// In en, this message translates to:
  /// **'Admin'**
  String get txAdmin;

  /// No description provided for @txAllCategories.
  ///
  /// In en, this message translates to:
  /// **'All Categories'**
  String get txAllCategories;

  /// No description provided for @txAllNotificationsMarkedAsRead.
  ///
  /// In en, this message translates to:
  /// **'All notifications marked as read'**
  String get txAllNotificationsMarkedAsRead;

  /// No description provided for @txAllowAllMembersToPostIn.
  ///
  /// In en, this message translates to:
  /// **'Allow all members to post in this group'**
  String get txAllowAllMembersToPostIn;

  /// No description provided for @txAutofillWithAi.
  ///
  /// In en, this message translates to:
  /// **'Autofill with AI'**
  String get txAutofillWithAi;

  /// No description provided for @txAvailableOptions.
  ///
  /// In en, this message translates to:
  /// **'Available Options:'**
  String get txAvailableOptions;

  /// No description provided for @txAvailableForSkillSwap.
  ///
  /// In en, this message translates to:
  /// **'Available for Skill Swap'**
  String get txAvailableForSkillSwap;

  /// No description provided for @txBoostServiceVisibility.
  ///
  /// In en, this message translates to:
  /// **'Boost Service Visibility'**
  String get txBoostServiceVisibility;

  /// No description provided for @txBrowseTheSwapBoard.
  ///
  /// In en, this message translates to:
  /// **'Browse the Swap Board'**
  String get txBrowseTheSwapBoard;

  /// No description provided for @txBuyBoost.
  ///
  /// In en, this message translates to:
  /// **'Buy Boost'**
  String get txBuyBoost;

  /// No description provided for @txByCreatingAGroupYouAgree.
  ///
  /// In en, this message translates to:
  /// **'By creating a group, you agree to follow LifeKit community guidelines.'**
  String get txByCreatingAGroupYouAgree;

  /// No description provided for @txCalendar.
  ///
  /// In en, this message translates to:
  /// **'Calendar'**
  String get txCalendar;

  /// No description provided for @txCancelProposal.
  ///
  /// In en, this message translates to:
  /// **'Cancel Proposal'**
  String get txCancelProposal;

  /// No description provided for @txChangeAccountSetup.
  ///
  /// In en, this message translates to:
  /// **'Change account setup'**
  String get txChangeAccountSetup;

  /// No description provided for @txCheckYourConnectionAndTryAgain.
  ///
  /// In en, this message translates to:
  /// **'Check your connection and try again.'**
  String get txCheckYourConnectionAndTryAgain;

  /// No description provided for @txCheckout.
  ///
  /// In en, this message translates to:
  /// **'Checkout'**
  String get txCheckout;

  /// No description provided for @txChooseCategory.
  ///
  /// In en, this message translates to:
  /// **'Choose Category'**
  String get txChooseCategory;

  /// No description provided for @txChooseABoostDurationToRank.
  ///
  /// In en, this message translates to:
  /// **'Choose a boost duration to rank this service higher.'**
  String get txChooseABoostDurationToRank;

  /// No description provided for @txClosed.
  ///
  /// In en, this message translates to:
  /// **'Closed'**
  String get txClosed;

  /// No description provided for @txComments.
  ///
  /// In en, this message translates to:
  /// **'Comments'**
  String get txComments;

  /// No description provided for @txCopy.
  ///
  /// In en, this message translates to:
  /// **'Copy'**
  String get txCopy;

  /// No description provided for @txCopyInviteLink.
  ///
  /// In en, this message translates to:
  /// **'Copy Invite Link'**
  String get txCopyInviteLink;

  /// No description provided for @txCouldNotLoad.
  ///
  /// In en, this message translates to:
  /// **'Could not load'**
  String get txCouldNotLoad;

  /// No description provided for @txCreateGroup.
  ///
  /// In en, this message translates to:
  /// **'Create Group'**
  String get txCreateGroup;

  /// No description provided for @txCreateNewService.
  ///
  /// In en, this message translates to:
  /// **'Create New Service'**
  String get txCreateNewService;

  /// No description provided for @txCreateNewServicesToShowcaseYour.
  ///
  /// In en, this message translates to:
  /// **'Create new services to showcase your skills and connect with more customers'**
  String get txCreateNewServicesToShowcaseYour;

  /// No description provided for @txCreateOneToGetStarted.
  ///
  /// In en, this message translates to:
  /// **'Create one to get started!'**
  String get txCreateOneToGetStarted;

  /// No description provided for @txCurrent.
  ///
  /// In en, this message translates to:
  /// **'Current'**
  String get txCurrent;

  /// No description provided for @txDeleteGroup.
  ///
  /// In en, this message translates to:
  /// **'Delete Group'**
  String get txDeleteGroup;

  /// No description provided for @txDeleteService.
  ///
  /// In en, this message translates to:
  /// **'Delete Service?'**
  String get txDeleteService;

  /// No description provided for @txDescribeTheServiceYouWantTo.
  ///
  /// In en, this message translates to:
  /// **'Describe the service you want to offer and AI will fill in the details for you.'**
  String get txDescribeTheServiceYouWantTo;

  /// No description provided for @txDeselectAll.
  ///
  /// In en, this message translates to:
  /// **'Deselect all'**
  String get txDeselectAll;

  /// No description provided for @txDetailsOptional.
  ///
  /// In en, this message translates to:
  /// **'Details (optional)'**
  String get txDetailsOptional;

  /// No description provided for @txDisableSkillSwap.
  ///
  /// In en, this message translates to:
  /// **'Disable Skill Swap?'**
  String get txDisableSkillSwap;

  /// No description provided for @txDiscussion.
  ///
  /// In en, this message translates to:
  /// **'Discussion'**
  String get txDiscussion;

  /// No description provided for @txDownloadPdf.
  ///
  /// In en, this message translates to:
  /// **'Share receipt'**
  String get txDownloadPdf;

  /// No description provided for @txEditLimitReached.
  ///
  /// In en, this message translates to:
  /// **'Edit Limit Reached'**
  String get txEditLimitReached;

  /// No description provided for @txEditService.
  ///
  /// In en, this message translates to:
  /// **'Edit Service'**
  String get txEditService;

  /// No description provided for @txEnterAmount.
  ///
  /// In en, this message translates to:
  /// **'Enter Amount'**
  String get txEnterAmount;

  /// No description provided for @txExpandYourReach.
  ///
  /// In en, this message translates to:
  /// **'Expand Your Reach'**
  String get txExpandYourReach;

  /// No description provided for @txFeatured.
  ///
  /// In en, this message translates to:
  /// **'Featured'**
  String get txFeatured;

  /// No description provided for @txFindMyAiMatch.
  ///
  /// In en, this message translates to:
  /// **'Find My AI Match'**
  String get txFindMyAiMatch;

  /// No description provided for @txFindingTheBestOpportunitiesForYou.
  ///
  /// In en, this message translates to:
  /// **'Finding the best opportunities for you'**
  String get txFindingTheBestOpportunitiesForYou;

  /// No description provided for @txGenerate.
  ///
  /// In en, this message translates to:
  /// **'Generate'**
  String get txGenerate;

  /// No description provided for @txHowSkillSwapWorks.
  ///
  /// In en, this message translates to:
  /// **'How Skill Swap Works'**
  String get txHowSkillSwapWorks;

  /// No description provided for @txHowWasYourExperienceWith.
  ///
  /// In en, this message translates to:
  /// **'How was your experience with:'**
  String get txHowWasYourExperienceWith;

  /// No description provided for @txHubLimitReached.
  ///
  /// In en, this message translates to:
  /// **'Hub Limit Reached'**
  String get txHubLimitReached;

  /// No description provided for @txImageAttached.
  ///
  /// In en, this message translates to:
  /// **'Image attached 📎'**
  String get txImageAttached;

  /// No description provided for @txInsufficientBalance.
  ///
  /// In en, this message translates to:
  /// **'Insufficient Balance'**
  String get txInsufficientBalance;

  /// No description provided for @txJoinHub.
  ///
  /// In en, this message translates to:
  /// **'Join Hub'**
  String get txJoinHub;

  /// No description provided for @txJoinThisCommunity.
  ///
  /// In en, this message translates to:
  /// **'Join this Community'**
  String get txJoinThisCommunity;

  /// No description provided for @txKeepOff.
  ///
  /// In en, this message translates to:
  /// **'Keep Off'**
  String get txKeepOff;

  /// No description provided for @txLast7Days.
  ///
  /// In en, this message translates to:
  /// **'Last 7 Days'**
  String get txLast7Days;

  /// No description provided for @txLater.
  ///
  /// In en, this message translates to:
  /// **'Later'**
  String get txLater;

  /// No description provided for @txLeaveGroup.
  ///
  /// In en, this message translates to:
  /// **'Leave Group'**
  String get txLeaveGroup;

  /// No description provided for @txLifekitWallet.
  ///
  /// In en, this message translates to:
  /// **'LifeKit Wallet'**
  String get txLifekitWallet;

  /// No description provided for @txLoadingYourResults.
  ///
  /// In en, this message translates to:
  /// **'Loading your results…'**
  String get txLoadingYourResults;

  /// No description provided for @txLoadingYourServices.
  ///
  /// In en, this message translates to:
  /// **'Loading your services...'**
  String get txLoadingYourServices;

  /// No description provided for @txMarkAllRead.
  ///
  /// In en, this message translates to:
  /// **'Mark all read'**
  String get txMarkAllRead;

  /// No description provided for @txMarkAsDone.
  ///
  /// In en, this message translates to:
  /// **'Mark as Done?'**
  String get txMarkAsDone;

  /// No description provided for @txMessagingIsDisabledForCompletedOr.
  ///
  /// In en, this message translates to:
  /// **'Messaging is disabled for completed or cancelled services.'**
  String get txMessagingIsDisabledForCompletedOr;

  /// No description provided for @txMyHubs.
  ///
  /// In en, this message translates to:
  /// **'My Hubs'**
  String get txMyHubs;

  /// No description provided for @txMyServices.
  ///
  /// In en, this message translates to:
  /// **'My Services'**
  String get txMyServices;

  /// No description provided for @txNoAiSuggestionsRightNow.
  ///
  /// In en, this message translates to:
  /// **'No AI suggestions right now.'**
  String get txNoAiSuggestionsRightNow;

  /// No description provided for @txNoAvailabilityFoundProposalWillBe.
  ///
  /// In en, this message translates to:
  /// **'No availability found — proposal will be sent without a date.'**
  String get txNoAvailabilityFoundProposalWillBe;

  /// No description provided for @txNoCommentsYetBeTheFirst.
  ///
  /// In en, this message translates to:
  /// **'No comments yet. Be the first!'**
  String get txNoCommentsYetBeTheFirst;

  /// No description provided for @txNoCommunitiesYet.
  ///
  /// In en, this message translates to:
  /// **'No communities yet.'**
  String get txNoCommunitiesYet;

  /// No description provided for @txNoNotificationsYet.
  ///
  /// In en, this message translates to:
  /// **'No notifications yet'**
  String get txNoNotificationsYet;

  /// No description provided for @txNoOptionsAddedYet.
  ///
  /// In en, this message translates to:
  /// **'No options added yet'**
  String get txNoOptionsAddedYet;

  /// No description provided for @txNoOtherServices.
  ///
  /// In en, this message translates to:
  /// **'No other services.'**
  String get txNoOtherServices;

  /// No description provided for @txNoPlacesFound.
  ///
  /// In en, this message translates to:
  /// **'No places found.'**
  String get txNoPlacesFound;

  /// No description provided for @txNoQuestionsYetBeTheFirst.
  ///
  /// In en, this message translates to:
  /// **'No questions yet. Be the first to ask!'**
  String get txNoQuestionsYetBeTheFirst;

  /// No description provided for @txNoSavedPostsYet.
  ///
  /// In en, this message translates to:
  /// **'No saved posts yet'**
  String get txNoSavedPostsYet;

  /// No description provided for @txNoServicesYet.
  ///
  /// In en, this message translates to:
  /// **'No services yet'**
  String get txNoServicesYet;

  /// No description provided for @txNoteOptional.
  ///
  /// In en, this message translates to:
  /// **'Note (optional)'**
  String get txNoteOptional;

  /// No description provided for @txNothingHereYet.
  ///
  /// In en, this message translates to:
  /// **'Nothing here yet'**
  String get txNothingHereYet;

  /// No description provided for @txNotificationDeleted.
  ///
  /// In en, this message translates to:
  /// **'Notification deleted'**
  String get txNotificationDeleted;

  /// No description provided for @txNumberOfTickets.
  ///
  /// In en, this message translates to:
  /// **'Number of Tickets'**
  String get txNumberOfTickets;

  /// No description provided for @txOnline.
  ///
  /// In en, this message translates to:
  /// **'Online'**
  String get txOnline;

  /// No description provided for @txOnly3CommissionUpTo5.
  ///
  /// In en, this message translates to:
  /// **'Free Helper Plus trial: up to 3 listings!'**
  String get txOnly3CommissionUpTo5;

  /// No description provided for @txOpenPosting.
  ///
  /// In en, this message translates to:
  /// **'Open Posting'**
  String get txOpenPosting;

  /// No description provided for @txOpening.
  ///
  /// In en, this message translates to:
  /// **'Opening...'**
  String get txOpening;

  /// No description provided for @txOurAiHasBeenTrackingDemand.
  ///
  /// In en, this message translates to:
  /// **'Our AI has been tracking demand in your area. New service opportunities are waiting for you!'**
  String get txOurAiHasBeenTrackingDemand;

  /// No description provided for @txOwner.
  ///
  /// In en, this message translates to:
  /// **'Owner'**
  String get txOwner;

  /// No description provided for @txPayWithWallet.
  ///
  /// In en, this message translates to:
  /// **'Pay with Wallet'**
  String get txPayWithWallet;

  /// No description provided for @txPaymentSuccessful.
  ///
  /// In en, this message translates to:
  /// **'Payment Successful'**
  String get txPaymentSuccessful;

  /// No description provided for @txPaymentSuccessful2.
  ///
  /// In en, this message translates to:
  /// **'Payment Successful!'**
  String get txPaymentSuccessful2;

  /// No description provided for @txPendingProposals.
  ///
  /// In en, this message translates to:
  /// **'Pending Proposals'**
  String get txPendingProposals;

  /// No description provided for @txPermanentlyRemovesAllContent.
  ///
  /// In en, this message translates to:
  /// **'Permanently removes all content'**
  String get txPermanentlyRemovesAllContent;

  /// No description provided for @txPlanLimitReached.
  ///
  /// In en, this message translates to:
  /// **'Plan Limit Reached'**
  String get txPlanLimitReached;

  /// No description provided for @txPostYourFirstServiceStartEarning.
  ///
  /// In en, this message translates to:
  /// **'Post your first service\n& start earning!'**
  String get txPostYourFirstServiceStartEarning;

  /// No description provided for @txPriceNotSet.
  ///
  /// In en, this message translates to:
  /// **'Price not set'**
  String get txPriceNotSet;

  /// No description provided for @txProviders.
  ///
  /// In en, this message translates to:
  /// **'Providers'**
  String get txProviders;

  /// No description provided for @txReason.
  ///
  /// In en, this message translates to:
  /// **'Reason'**
  String get txReason;

  /// No description provided for @txReportIssue.
  ///
  /// In en, this message translates to:
  /// **'Report Issue'**
  String get txReportIssue;

  /// No description provided for @txReportUser.
  ///
  /// In en, this message translates to:
  /// **'Report User'**
  String get txReportUser;

  /// No description provided for @txRequestACategory.
  ///
  /// In en, this message translates to:
  /// **'Request a Category'**
  String get txRequestACategory;

  /// No description provided for @txReviewsFor.
  ///
  /// In en, this message translates to:
  /// **'Reviews for'**
  String get txReviewsFor;

  /// No description provided for @txReviewsWillAppearHere.
  ///
  /// In en, this message translates to:
  /// **'Reviews will appear here'**
  String get txReviewsWillAppearHere;

  /// No description provided for @txService.
  ///
  /// In en, this message translates to:
  /// **'SERVICE'**
  String get txService;

  /// No description provided for @txSuggested.
  ///
  /// In en, this message translates to:
  /// **'SUGGESTED'**
  String get txSuggested;

  /// No description provided for @txSaveChanges.
  ///
  /// In en, this message translates to:
  /// **'Save Changes'**
  String get txSaveChanges;

  /// No description provided for @txSaveTimeByInsertingPreWritten.
  ///
  /// In en, this message translates to:
  /// **'Save time by inserting pre-written templates.'**
  String get txSaveTimeByInsertingPreWritten;

  /// No description provided for @txSavedReplies.
  ///
  /// In en, this message translates to:
  /// **'Saved Replies'**
  String get txSavedReplies;

  /// No description provided for @txSavedPosts.
  ///
  /// In en, this message translates to:
  /// **'Saved posts'**
  String get txSavedPosts;

  /// No description provided for @txSayHello.
  ///
  /// In en, this message translates to:
  /// **'Say Hello!'**
  String get txSayHello;

  /// No description provided for @txSeeAll.
  ///
  /// In en, this message translates to:
  /// **'See All'**
  String get txSeeAll;

  /// No description provided for @txSeeAllOpenSwapProposalsPost.
  ///
  /// In en, this message translates to:
  /// **'See all open swap proposals & post your own'**
  String get txSeeAllOpenSwapProposalsPost;

  /// No description provided for @txServiceCategories.
  ///
  /// In en, this message translates to:
  /// **'Service Categories'**
  String get txServiceCategories;

  /// No description provided for @txServiceFee.
  ///
  /// In en, this message translates to:
  /// **'Service Fee'**
  String get txServiceFee;

  /// No description provided for @txServiceVisibility.
  ///
  /// In en, this message translates to:
  /// **'Service Visibility'**
  String get txServiceVisibility;

  /// No description provided for @txServicesOpenToSkillTrading.
  ///
  /// In en, this message translates to:
  /// **'Services open to skill trading'**
  String get txServicesOpenToSkillTrading;

  /// No description provided for @txShareAService.
  ///
  /// In en, this message translates to:
  /// **'Share a Service'**
  String get txShareAService;

  /// No description provided for @txShareYourProfile.
  ///
  /// In en, this message translates to:
  /// **'Share your profile'**
  String get txShareYourProfile;

  /// No description provided for @txSkillSwapContract.
  ///
  /// In en, this message translates to:
  /// **'Skill Swap Contract'**
  String get txSkillSwapContract;

  /// No description provided for @txSkillSwapHub.
  ///
  /// In en, this message translates to:
  /// **'Skill Swap Hub'**
  String get txSkillSwapHub;

  /// No description provided for @txSortResults.
  ///
  /// In en, this message translates to:
  /// **'Sort Results'**
  String get txSortResults;

  /// No description provided for @txStartACommunity.
  ///
  /// In en, this message translates to:
  /// **'Start a Community'**
  String get txStartACommunity;

  /// No description provided for @txStartTheConversationToDiscussDetails.
  ///
  /// In en, this message translates to:
  /// **'Start the conversation to discuss details.'**
  String get txStartTheConversationToDiscussDetails;

  /// No description provided for @txStartTheConversation.
  ///
  /// In en, this message translates to:
  /// **'Start the conversation ✨'**
  String get txStartTheConversation;

  /// No description provided for @txStartingFrom.
  ///
  /// In en, this message translates to:
  /// **'Starting from'**
  String get txStartingFrom;

  /// No description provided for @txSubmitDispute.
  ///
  /// In en, this message translates to:
  /// **'Submit Dispute'**
  String get txSubmitDispute;

  /// No description provided for @txSubmitReport.
  ///
  /// In en, this message translates to:
  /// **'Submit Report'**
  String get txSubmitReport;

  /// No description provided for @txSubmitRequest.
  ///
  /// In en, this message translates to:
  /// **'Submit Request'**
  String get txSubmitRequest;

  /// No description provided for @txTag.
  ///
  /// In en, this message translates to:
  /// **'Tag:'**
  String get txTag;

  /// No description provided for @txTapToSearch.
  ///
  /// In en, this message translates to:
  /// **'Tap to search'**
  String get txTapToSearch;

  /// No description provided for @txTapToUploadUpTo5.
  ///
  /// In en, this message translates to:
  /// **'Tap to upload up to 5 photos'**
  String get txTapToUploadUpTo5;

  /// No description provided for @txTheGroupOwnerCannotBeRemoved.
  ///
  /// In en, this message translates to:
  /// **'The group owner cannot be removed.'**
  String get txTheGroupOwnerCannotBeRemoved;

  /// No description provided for @txThisServiceIsNowLockedPlease.
  ///
  /// In en, this message translates to:
  /// **'This service is now locked. Please contact support to request further changes.'**
  String get txThisServiceIsNowLockedPlease;

  /// No description provided for @txThisWillFreeUpASlot.
  ///
  /// In en, this message translates to:
  /// **'This will free up a slot in your plan, but this action is permanent.'**
  String get txThisWillFreeUpASlot;

  /// No description provided for @txThisWillMarkTheBookingAs.
  ///
  /// In en, this message translates to:
  /// **'This will mark the booking as completed.'**
  String get txThisWillMarkTheBookingAs;

  /// No description provided for @txTipTapOnAServiceItem.
  ///
  /// In en, this message translates to:
  /// **'Tip: Tap on a service item to view full details.'**
  String get txTipTapOnAServiceItem;

  /// No description provided for @txTradeSkillsBuildYourWorld.
  ///
  /// In en, this message translates to:
  /// **'Trade skills. Build your world.'**
  String get txTradeSkillsBuildYourWorld;

  /// No description provided for @txTradingSkillsIsTheFastestWay.
  ///
  /// In en, this message translates to:
  /// **'Trading skills is the fastest way to grow your network and get free services!'**
  String get txTradingSkillsIsTheFastestWay;

  /// No description provided for @txTransactionReceipt.
  ///
  /// In en, this message translates to:
  /// **'Transaction Receipt'**
  String get txTransactionReceipt;

  /// No description provided for @txTryUpdatingYourProfileBioAnd.
  ///
  /// In en, this message translates to:
  /// **'Try updating your profile bio and skills.'**
  String get txTryUpdatingYourProfileBioAnd;

  /// No description provided for @txTurnOn.
  ///
  /// In en, this message translates to:
  /// **'Turn On ⚡'**
  String get txTurnOn;

  /// No description provided for @txUpdatingService.
  ///
  /// In en, this message translates to:
  /// **'Updating service…'**
  String get txUpdatingService;

  /// No description provided for @txUpgradeNow.
  ///
  /// In en, this message translates to:
  /// **'Upgrade Now'**
  String get txUpgradeNow;

  /// No description provided for @txUpgradeNowUnlockMoreHubs.
  ///
  /// In en, this message translates to:
  /// **'Upgrade Now — Unlock More Hubs'**
  String get txUpgradeNowUnlockMoreHubs;

  /// No description provided for @txUpgradeToProToUseSaved.
  ///
  /// In en, this message translates to:
  /// **'Upgrade to Pro to use Saved Replies'**
  String get txUpgradeToProToUseSaved;

  /// No description provided for @txUpgradeToUnlockThisHub.
  ///
  /// In en, this message translates to:
  /// **'Upgrade to unlock this hub'**
  String get txUpgradeToUnlockThisHub;

  /// No description provided for @txViewMap.
  ///
  /// In en, this message translates to:
  /// **'View Map'**
  String get txViewMap;

  /// No description provided for @txViewPlans.
  ///
  /// In en, this message translates to:
  /// **'View Plans'**
  String get txViewPlans;

  /// No description provided for @txViewOnMap.
  ///
  /// In en, this message translates to:
  /// **'View on Map'**
  String get txViewOnMap;

  /// No description provided for @txWaitingForTheOtherPartyTo.
  ///
  /// In en, this message translates to:
  /// **'Waiting for the other party to confirm'**
  String get txWaitingForTheOtherPartyTo;

  /// No description provided for @txWhatServiceAreYouOffering.
  ///
  /// In en, this message translates to:
  /// **'What service are you offering?'**
  String get txWhatServiceAreYouOffering;

  /// No description provided for @txYouNeedMoreWalletBalanceTo.
  ///
  /// In en, this message translates to:
  /// **'You need more wallet balance to continue. Add money now?'**
  String get txYouNeedMoreWalletBalanceTo;

  /// No description provided for @txYourServices.
  ///
  /// In en, this message translates to:
  /// **'Your Services'**
  String get txYourServices;

  /// No description provided for @txYourTicketsHaveBeenSentTo.
  ///
  /// In en, this message translates to:
  /// **'Show this QR code at the entrance.'**
  String get txYourTicketsHaveBeenSentTo;

  /// No description provided for @txCreateService.
  ///
  /// In en, this message translates to:
  /// **'✨ Create Service'**
  String get txCreateService;

  /// No description provided for @txAiPitch.
  ///
  /// In en, this message translates to:
  /// **'✨ AI Pitch'**
  String get txAiPitch;

  /// No description provided for @txViewAiOpportunityRadar.
  ///
  /// In en, this message translates to:
  /// **'✨ View AI Opportunity Radar'**
  String get txViewAiOpportunityRadar;

  /// No description provided for @txLaunchSpecialLimitedTime.
  ///
  /// In en, this message translates to:
  /// **'🎉 Launch Special — Limited Time'**
  String get txLaunchSpecialLimitedTime;

  /// No description provided for @txTrendingThisWeek.
  ///
  /// In en, this message translates to:
  /// **'🔥 Trending This Week'**
  String get txTrendingThisWeek;

  /// No description provided for @chatSendPhoto.
  ///
  /// In en, this message translates to:
  /// **'Send a photo'**
  String get chatSendPhoto;

  /// No description provided for @timeJustNow.
  ///
  /// In en, this message translates to:
  /// **'Just now'**
  String get timeJustNow;

  /// No description provided for @timeMinutesAgo.
  ///
  /// In en, this message translates to:
  /// **'{n}m ago'**
  String timeMinutesAgo(int n);

  /// No description provided for @timeHoursAgo.
  ///
  /// In en, this message translates to:
  /// **'{n}h ago'**
  String timeHoursAgo(int n);

  /// No description provided for @timeDaysAgo.
  ///
  /// In en, this message translates to:
  /// **'{n}d ago'**
  String timeDaysAgo(int n);

  /// No description provided for @dateToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get dateToday;

  /// No description provided for @dateYesterday.
  ///
  /// In en, this message translates to:
  /// **'Yesterday'**
  String get dateYesterday;

  /// Shown on iOS instead of an upgrade prompt when a plan limit is hit
  ///
  /// In en, this message translates to:
  /// **'You have reached the limit for your account.'**
  String get planLimitReached;

  /// Shown on iOS instead of an upgrade prompt for paid features
  ///
  /// In en, this message translates to:
  /// **'This feature is not available for your account yet.'**
  String get featureNotAvailable;

  /// Booking screen: address field for home/outdoor services
  ///
  /// In en, this message translates to:
  /// **'Address or meeting point'**
  String get bookAddressHint;

  /// Booking screen: address missing for home/outdoor services
  ///
  /// In en, this message translates to:
  /// **'Please add the address or meeting point.'**
  String get bookAddressRequired;

  /// No description provided for @trackLocation.
  ///
  /// In en, this message translates to:
  /// **'Location'**
  String get trackLocation;

  /// No description provided for @trackNotes.
  ///
  /// In en, this message translates to:
  /// **'Notes'**
  String get trackNotes;

  /// No description provided for @trackType.
  ///
  /// In en, this message translates to:
  /// **'Type'**
  String get trackType;

  /// No description provided for @trackEditBooking.
  ///
  /// In en, this message translates to:
  /// **'Edit booking'**
  String get trackEditBooking;

  /// No description provided for @trackCancelBooking.
  ///
  /// In en, this message translates to:
  /// **'Cancel booking'**
  String get trackCancelBooking;

  /// No description provided for @trackCancelConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Cancel this booking?'**
  String get trackCancelConfirmTitle;

  /// No description provided for @trackCancelConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'The provider hasn’t accepted yet. Your money goes straight back to your wallet.'**
  String get trackCancelConfirmBody;

  /// No description provided for @trackKeepBooking.
  ///
  /// In en, this message translates to:
  /// **'Keep it'**
  String get trackKeepBooking;

  /// No description provided for @trackCancelledRefunded.
  ///
  /// In en, this message translates to:
  /// **'Booking cancelled. Your money is back in your wallet.'**
  String get trackCancelledRefunded;

  /// No description provided for @trackChangeTime.
  ///
  /// In en, this message translates to:
  /// **'Date & time'**
  String get trackChangeTime;

  /// No description provided for @trackSaveChanges.
  ///
  /// In en, this message translates to:
  /// **'Save changes'**
  String get trackSaveChanges;

  /// No description provided for @trackBookingUpdated.
  ///
  /// In en, this message translates to:
  /// **'Booking updated. The provider has been notified.'**
  String get trackBookingUpdated;

  /// No description provided for @reviewRateProviderTitle.
  ///
  /// In en, this message translates to:
  /// **'Rate your provider'**
  String get reviewRateProviderTitle;

  /// No description provided for @reviewRateClientTitle.
  ///
  /// In en, this message translates to:
  /// **'Rate your client'**
  String get reviewRateClientTitle;

  /// No description provided for @reviewTapToRate.
  ///
  /// In en, this message translates to:
  /// **'Tap a star to rate'**
  String get reviewTapToRate;

  /// No description provided for @reviewRating1.
  ///
  /// In en, this message translates to:
  /// **'Terrible'**
  String get reviewRating1;

  /// No description provided for @reviewRating2.
  ///
  /// In en, this message translates to:
  /// **'Poor'**
  String get reviewRating2;

  /// No description provided for @reviewRating3.
  ///
  /// In en, this message translates to:
  /// **'Okay'**
  String get reviewRating3;

  /// No description provided for @reviewRating4.
  ///
  /// In en, this message translates to:
  /// **'Good'**
  String get reviewRating4;

  /// No description provided for @reviewRating5.
  ///
  /// In en, this message translates to:
  /// **'Excellent'**
  String get reviewRating5;

  /// No description provided for @reviewWhatStoodOut.
  ///
  /// In en, this message translates to:
  /// **'What stood out?'**
  String get reviewWhatStoodOut;

  /// No description provided for @reviewTellMore.
  ///
  /// In en, this message translates to:
  /// **'Tell others more (optional)'**
  String get reviewTellMore;

  /// No description provided for @reviewCommentHint.
  ///
  /// In en, this message translates to:
  /// **'What went well? What could be better?'**
  String get reviewCommentHint;

  /// No description provided for @reviewTagOnTime.
  ///
  /// In en, this message translates to:
  /// **'On time'**
  String get reviewTagOnTime;

  /// No description provided for @reviewTagFriendly.
  ///
  /// In en, this message translates to:
  /// **'Friendly'**
  String get reviewTagFriendly;

  /// No description provided for @reviewTagQuality.
  ///
  /// In en, this message translates to:
  /// **'Great quality'**
  String get reviewTagQuality;

  /// No description provided for @reviewTagValue.
  ///
  /// In en, this message translates to:
  /// **'Good value'**
  String get reviewTagValue;

  /// No description provided for @reviewTagProfessional.
  ///
  /// In en, this message translates to:
  /// **'Professional'**
  String get reviewTagProfessional;

  /// No description provided for @reviewTagCommunication.
  ///
  /// In en, this message translates to:
  /// **'Clear communication'**
  String get reviewTagCommunication;

  /// No description provided for @reviewTagRespectful.
  ///
  /// In en, this message translates to:
  /// **'Respectful'**
  String get reviewTagRespectful;

  /// No description provided for @reviewTagEasy.
  ///
  /// In en, this message translates to:
  /// **'Easy to work with'**
  String get reviewTagEasy;

  /// No description provided for @editProfileUsername.
  ///
  /// In en, this message translates to:
  /// **'Username'**
  String get editProfileUsername;

  /// No description provided for @editProfileBio.
  ///
  /// In en, this message translates to:
  /// **'Bio'**
  String get editProfileBio;

  /// No description provided for @editProfileNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Please enter your name.'**
  String get editProfileNameRequired;

  /// No description provided for @checkoutTitle.
  ///
  /// In en, this message translates to:
  /// **'Confirm booking'**
  String get checkoutTitle;

  /// No description provided for @checkoutPriceLabel.
  ///
  /// In en, this message translates to:
  /// **'Price — you pay the provider'**
  String get checkoutPriceLabel;

  /// No description provided for @checkoutServicePrice.
  ///
  /// In en, this message translates to:
  /// **'Service price'**
  String get checkoutServicePrice;

  /// Checkout line for the platform fee, with its percentage
  ///
  /// In en, this message translates to:
  /// **'Service fee ({percent}%)'**
  String checkoutServiceFee(String percent);

  /// No description provided for @directPayTitle.
  ///
  /// In en, this message translates to:
  /// **'Pay the provider directly'**
  String get directPayTitle;

  /// No description provided for @directPayBody.
  ///
  /// In en, this message translates to:
  /// **'Once the provider accepts, you pay them directly, in cash or by bank transfer. You can agree the details in chat.'**
  String get directPayBody;

  /// No description provided for @checkoutSendRequest.
  ///
  /// In en, this message translates to:
  /// **'Send booking request'**
  String get checkoutSendRequest;

  /// No description provided for @bookingRequestSent.
  ///
  /// In en, this message translates to:
  /// **'Booking request sent!'**
  String get bookingRequestSent;

  /// No description provided for @eventPayAtEvent.
  ///
  /// In en, this message translates to:
  /// **'Pay at the event'**
  String get eventPayAtEvent;

  /// No description provided for @dashboardPaidDirectly.
  ///
  /// In en, this message translates to:
  /// **'Paid to you directly'**
  String get dashboardPaidDirectly;

  /// No description provided for @trackHdrRequestedSubDirect.
  ///
  /// In en, this message translates to:
  /// **'They\'ll accept or decline your request soon.'**
  String get trackHdrRequestedSubDirect;

  /// No description provided for @trackHdrActionClientSubDirect.
  ///
  /// In en, this message translates to:
  /// **'Confirm once you\'ve received the service.'**
  String get trackHdrActionClientSubDirect;

  /// No description provided for @trackHdrCompletedSubDirect.
  ///
  /// In en, this message translates to:
  /// **'This booking is complete. Thanks for using LifeKit.'**
  String get trackHdrCompletedSubDirect;

  /// No description provided for @trackHdrOverdueSubDirect.
  ///
  /// In en, this message translates to:
  /// **'Please confirm the service was completed, or report an issue.'**
  String get trackHdrOverdueSubDirect;

  /// No description provided for @trackHdrDisputedSubDirect.
  ///
  /// In en, this message translates to:
  /// **'Our team is reviewing this dispute and will be in touch.'**
  String get trackHdrDisputedSubDirect;

  /// No description provided for @trackHdrCancelledSubDirect.
  ///
  /// In en, this message translates to:
  /// **'This booking was cancelled.'**
  String get trackHdrCancelledSubDirect;

  /// No description provided for @trackEscrowBodyDirect.
  ///
  /// In en, this message translates to:
  /// **'The provider marked this job as done. If you don\'t confirm or report an issue, it\'s marked completed automatically in 48 hours.'**
  String get trackEscrowBodyDirect;

  /// No description provided for @trackDirectPayInfo.
  ///
  /// In en, this message translates to:
  /// **'You pay the provider directly — agree the details in chat.'**
  String get trackDirectPayInfo;

  /// No description provided for @trackStepDone.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get trackStepDone;

  /// No description provided for @trackStepDoneSub.
  ///
  /// In en, this message translates to:
  /// **'Booking completed'**
  String get trackStepDoneSub;

  /// No description provided for @trackCancelConfirmBodyDirect.
  ///
  /// In en, this message translates to:
  /// **'The provider hasn\'t accepted yet, so you can cancel now.'**
  String get trackCancelConfirmBodyDirect;

  /// No description provided for @trackCancelledDirect.
  ///
  /// In en, this message translates to:
  /// **'Booking cancelled.'**
  String get trackCancelledDirect;

  /// No description provided for @payDetailsTitle.
  ///
  /// In en, this message translates to:
  /// **'Payment details'**
  String get payDetailsTitle;

  /// No description provided for @payDetailsIntro.
  ///
  /// In en, this message translates to:
  /// **'Choose how clients pay you after the service: cash, bank transfer or both. The service price goes straight to you; LifeKit only charges clients a small booking fee by card.'**
  String get payDetailsIntro;

  /// No description provided for @payMethodsHeading.
  ///
  /// In en, this message translates to:
  /// **'Ways you accept payment'**
  String get payMethodsHeading;

  /// No description provided for @payMethodCash.
  ///
  /// In en, this message translates to:
  /// **'Cash'**
  String get payMethodCash;

  /// No description provided for @payMethodCard.
  ///
  /// In en, this message translates to:
  /// **'Card'**
  String get payMethodCard;

  /// No description provided for @payMethodTransfer.
  ///
  /// In en, this message translates to:
  /// **'Bank transfer'**
  String get payMethodTransfer;

  /// No description provided for @payBankHeading.
  ///
  /// In en, this message translates to:
  /// **'Bank details'**
  String get payBankHeading;

  /// No description provided for @payBankName.
  ///
  /// In en, this message translates to:
  /// **'Bank name (optional)'**
  String get payBankName;

  /// No description provided for @payAccountHolder.
  ///
  /// In en, this message translates to:
  /// **'Account holder name'**
  String get payAccountHolder;

  /// No description provided for @payIban.
  ///
  /// In en, this message translates to:
  /// **'IBAN'**
  String get payIban;

  /// No description provided for @payIbanHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. GE29 NB00 0000 0101 9049 17'**
  String get payIbanHint;

  /// No description provided for @payIbanInvalid.
  ///
  /// In en, this message translates to:
  /// **'That IBAN doesn\'t look right. Please check it.'**
  String get payIbanInvalid;

  /// No description provided for @payHolderRequired.
  ///
  /// In en, this message translates to:
  /// **'Add the account holder\'s name.'**
  String get payHolderRequired;

  /// No description provided for @payPickOne.
  ///
  /// In en, this message translates to:
  /// **'Choose at least one way to get paid.'**
  String get payPickOne;

  /// No description provided for @paySaved.
  ///
  /// In en, this message translates to:
  /// **'Payment details saved.'**
  String get paySaved;

  /// No description provided for @payPrivacyNote.
  ///
  /// In en, this message translates to:
  /// **'Only a client whose booking you\'ve accepted can see your bank details, and only until they\'ve paid.'**
  String get payPrivacyNote;

  /// No description provided for @payAccepts.
  ///
  /// In en, this message translates to:
  /// **'Accepts'**
  String get payAccepts;

  /// No description provided for @payHowToPay.
  ///
  /// In en, this message translates to:
  /// **'How to pay'**
  String get payHowToPay;

  /// No description provided for @payHowToPayNoDetails.
  ///
  /// In en, this message translates to:
  /// **'{name} hasn\'t added payment details yet. Ask them in chat how to pay.'**
  String payHowToPayNoDetails(String name);

  /// No description provided for @payBankAfterAccept.
  ///
  /// In en, this message translates to:
  /// **'Bank details appear here once {name} accepts your booking.'**
  String payBankAfterAccept(String name);

  /// No description provided for @payCopy.
  ///
  /// In en, this message translates to:
  /// **'Copy'**
  String get payCopy;

  /// No description provided for @payCopied.
  ///
  /// In en, this message translates to:
  /// **'IBAN copied'**
  String get payCopied;

  /// No description provided for @paySafetyTip.
  ///
  /// In en, this message translates to:
  /// **'Only pay the account shown here, after the booking is accepted. Be careful if anyone asks you to pay a different account.'**
  String get paySafetyTip;

  /// No description provided for @payIvePaid.
  ///
  /// In en, this message translates to:
  /// **'I\'ve paid'**
  String get payIvePaid;

  /// No description provided for @payMarkPaidTitle.
  ///
  /// In en, this message translates to:
  /// **'Mark as paid?'**
  String get payMarkPaidTitle;

  /// No description provided for @payMarkPaidBody.
  ///
  /// In en, this message translates to:
  /// **'Only do this once you\'ve actually paid {name}.'**
  String payMarkPaidBody(String name);

  /// No description provided for @payMarkedPaid.
  ///
  /// In en, this message translates to:
  /// **'You marked this as paid — waiting for {name} to confirm.'**
  String payMarkedPaid(String name);

  /// No description provided for @payReceivedButton.
  ///
  /// In en, this message translates to:
  /// **'Payment received'**
  String get payReceivedButton;

  /// No description provided for @payReceivedTitle.
  ///
  /// In en, this message translates to:
  /// **'Confirm payment received?'**
  String get payReceivedTitle;

  /// No description provided for @payReceivedBody.
  ///
  /// In en, this message translates to:
  /// **'Only confirm once the money has reached you.'**
  String get payReceivedBody;

  /// No description provided for @payClientSaysPaid.
  ///
  /// In en, this message translates to:
  /// **'{name} says they\'ve paid. Confirm once you\'ve received it.'**
  String payClientSaysPaid(String name);

  /// No description provided for @payWaitingClient.
  ///
  /// In en, this message translates to:
  /// **'Waiting for the client to pay.'**
  String get payWaitingClient;

  /// No description provided for @payConfirmedDone.
  ///
  /// In en, this message translates to:
  /// **'Payment confirmed ✓'**
  String get payConfirmedDone;

  /// No description provided for @payAddYourDetails.
  ///
  /// In en, this message translates to:
  /// **'Add your payment details so clients know how to pay you.'**
  String get payAddYourDetails;

  /// No description provided for @payAddDetailsButton.
  ///
  /// In en, this message translates to:
  /// **'Add payment details'**
  String get payAddDetailsButton;

  /// No description provided for @feedsSavedToBookmarks.
  ///
  /// In en, this message translates to:
  /// **'Saved to your bookmarks'**
  String get feedsSavedToBookmarks;

  /// No description provided for @feedsRemovedFromBookmarks.
  ///
  /// In en, this message translates to:
  /// **'Removed from bookmarks'**
  String get feedsRemovedFromBookmarks;

  /// No description provided for @commentsSafetyWarning.
  ///
  /// In en, this message translates to:
  /// **'Contact details aren’t allowed in group comments.'**
  String get commentsSafetyWarning;

  /// No description provided for @commentsYou.
  ///
  /// In en, this message translates to:
  /// **'You'**
  String get commentsYou;

  /// No description provided for @commentsLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t load comments.'**
  String get commentsLoadFailed;

  /// No description provided for @commentsReplyingTo.
  ///
  /// In en, this message translates to:
  /// **'Replying to {name}'**
  String commentsReplyingTo(String name);

  /// No description provided for @commentsAddHint.
  ///
  /// In en, this message translates to:
  /// **'Add a comment…'**
  String get commentsAddHint;

  /// No description provided for @commentsReplyHint.
  ///
  /// In en, this message translates to:
  /// **'Write a reply…'**
  String get commentsReplyHint;

  /// No description provided for @commentsSending.
  ///
  /// In en, this message translates to:
  /// **'Sending…'**
  String get commentsSending;

  /// No description provided for @commentsReply.
  ///
  /// In en, this message translates to:
  /// **'Reply'**
  String get commentsReply;

  /// No description provided for @feedsPosted.
  ///
  /// In en, this message translates to:
  /// **'Posted! 🎉'**
  String get feedsPosted;

  /// No description provided for @feedsEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'Nothing here yet'**
  String get feedsEmptyTitle;

  /// No description provided for @feedsEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Be the first to share something with your community.'**
  String get feedsEmptyBody;

  /// No description provided for @groupWelcomeTitle.
  ///
  /// In en, this message translates to:
  /// **'Welcome to {name}!'**
  String groupWelcomeTitle(String name);

  /// No description provided for @groupWelcomeBody.
  ///
  /// In en, this message translates to:
  /// **'Say hi and tell everyone a skill you can share.'**
  String get groupWelcomeBody;

  /// No description provided for @groupSendFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t send. Try again.'**
  String get groupSendFailed;

  /// No description provided for @groupMembersCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 member} other{{count} members}}'**
  String groupMembersCount(int count);

  /// No description provided for @groupActiveNow.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 active now} other{{count} active now}}'**
  String groupActiveNow(int count);

  /// No description provided for @groupJoinToParticipate.
  ///
  /// In en, this message translates to:
  /// **'Join to take part'**
  String get groupJoinToParticipate;

  /// No description provided for @groupNotFound.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t find this community.'**
  String get groupNotFound;

  /// No description provided for @planTaskPaymentDetails.
  ///
  /// In en, this message translates to:
  /// **'Add your payment details so clients know how to pay you (cash, card or bank transfer).'**
  String get planTaskPaymentDetails;

  /// No description provided for @placesKmAway.
  ///
  /// In en, this message translates to:
  /// **'{km} km away'**
  String placesKmAway(String km);

  /// No description provided for @placesHoursListed.
  ///
  /// In en, this message translates to:
  /// **'Hours'**
  String get placesHoursListed;

  /// No description provided for @placesWebsite.
  ///
  /// In en, this message translates to:
  /// **'Website'**
  String get placesWebsite;

  /// No description provided for @placesPhone.
  ///
  /// In en, this message translates to:
  /// **'Phone'**
  String get placesPhone;

  /// No description provided for @placesTryAgainHint.
  ///
  /// In en, this message translates to:
  /// **'The map service can be busy. Try again in a moment.'**
  String get placesTryAgainHint;

  /// No description provided for @placesDirections.
  ///
  /// In en, this message translates to:
  /// **'Directions'**
  String get placesDirections;

  /// No description provided for @placesCall.
  ///
  /// In en, this message translates to:
  /// **'Call'**
  String get placesCall;

  /// No description provided for @placesShare.
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get placesShare;

  /// No description provided for @placesAddress.
  ///
  /// In en, this message translates to:
  /// **'Address'**
  String get placesAddress;

  /// No description provided for @placesOpeningHours.
  ///
  /// In en, this message translates to:
  /// **'Opening hours'**
  String get placesOpeningHours;

  /// No description provided for @placesAbout.
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get placesAbout;

  /// No description provided for @placesNoDetails.
  ///
  /// In en, this message translates to:
  /// **'The map doesn’t have more details about this place yet.'**
  String get placesNoDetails;

  /// No description provided for @placesDataCredit.
  ///
  /// In en, this message translates to:
  /// **'Map data © OpenStreetMap contributors'**
  String get placesDataCredit;

  /// No description provided for @notifWhatYouGet.
  ///
  /// In en, this message translates to:
  /// **'What you get'**
  String get notifWhatYouGet;

  /// No description provided for @notifInAppAlways.
  ///
  /// In en, this message translates to:
  /// **'Everything also appears in your notification list in the app.'**
  String get notifInAppAlways;

  /// No description provided for @notifPushComingSoon.
  ///
  /// In en, this message translates to:
  /// **'Push notifications are coming soon. Until then you’ll see everything in the app’s notification list, and important updates by email. Your choices below are saved for when push is switched on.'**
  String get notifPushComingSoon;

  /// No description provided for @notifPushShort.
  ///
  /// In en, this message translates to:
  /// **'Push'**
  String get notifPushShort;

  /// No description provided for @notifEmailShort.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get notifEmailShort;

  /// No description provided for @notifCatMessages.
  ///
  /// In en, this message translates to:
  /// **'Messages'**
  String get notifCatMessages;

  /// No description provided for @notifCatMessagesSub.
  ///
  /// In en, this message translates to:
  /// **'New chat messages'**
  String get notifCatMessagesSub;

  /// No description provided for @notifCatBookings.
  ///
  /// In en, this message translates to:
  /// **'Bookings & payments'**
  String get notifCatBookings;

  /// No description provided for @notifCatBookingsSub.
  ///
  /// In en, this message translates to:
  /// **'Requests, confirmations, payments, disputes'**
  String get notifCatBookingsSub;

  /// No description provided for @notifCatSwaps.
  ///
  /// In en, this message translates to:
  /// **'Skill swaps'**
  String get notifCatSwaps;

  /// No description provided for @notifCatSwapsSub.
  ///
  /// In en, this message translates to:
  /// **'Proposals and answers'**
  String get notifCatSwapsSub;

  /// No description provided for @notifCatReminders.
  ///
  /// In en, this message translates to:
  /// **'Reminders'**
  String get notifCatReminders;

  /// No description provided for @notifCatRemindersSub.
  ///
  /// In en, this message translates to:
  /// **'Upcoming bookings'**
  String get notifCatRemindersSub;

  /// No description provided for @notifCatCommunity.
  ///
  /// In en, this message translates to:
  /// **'Community'**
  String get notifCatCommunity;

  /// No description provided for @notifCatCommunitySub.
  ///
  /// In en, this message translates to:
  /// **'Comments, replies and event questions'**
  String get notifCatCommunitySub;

  /// No description provided for @notifCatAccount.
  ///
  /// In en, this message translates to:
  /// **'Account'**
  String get notifCatAccount;

  /// No description provided for @notifCatAccountSub.
  ///
  /// In en, this message translates to:
  /// **'Your plan and important account news'**
  String get notifCatAccountSub;

  /// No description provided for @notifCatTips.
  ///
  /// In en, this message translates to:
  /// **'Tips & updates'**
  String get notifCatTips;

  /// No description provided for @notifCatTipsSub.
  ///
  /// In en, this message translates to:
  /// **'Gracy’s tips and LifeKit news'**
  String get notifCatTipsSub;

  /// No description provided for @swapOfferHint.
  ///
  /// In en, this message translates to:
  /// **'Pick one of your services to trade.'**
  String get swapOfferHint;

  /// No description provided for @swapNoServicesTitle.
  ///
  /// In en, this message translates to:
  /// **'No services yet'**
  String get swapNoServicesTitle;

  /// No description provided for @swapCreateFirstService.
  ///
  /// In en, this message translates to:
  /// **'Create your first service'**
  String get swapCreateFirstService;

  /// No description provided for @swapCreateNewService.
  ///
  /// In en, this message translates to:
  /// **'Create a new service'**
  String get swapCreateNewService;

  /// No description provided for @swapProposalSentTitle.
  ///
  /// In en, this message translates to:
  /// **'Proposal sent!'**
  String get swapProposalSentTitle;

  /// No description provided for @swapSectionNeedsAnswer.
  ///
  /// In en, this message translates to:
  /// **'Waiting for your answer'**
  String get swapSectionNeedsAnswer;

  /// No description provided for @swapSectionAwaitingThem.
  ///
  /// In en, this message translates to:
  /// **'Waiting for their answer'**
  String get swapSectionAwaitingThem;

  /// No description provided for @swapSectionActive.
  ///
  /// In en, this message translates to:
  /// **'Active swaps'**
  String get swapSectionActive;

  /// No description provided for @swapSectionPast.
  ///
  /// In en, this message translates to:
  /// **'Completed & closed'**
  String get swapSectionPast;

  /// No description provided for @swapProposalSentBody.
  ///
  /// In en, this message translates to:
  /// **'We\'ve told {name}. You\'ll get a notification when they answer. You can follow it under My swaps → Outgoing.'**
  String swapProposalSentBody(String name);

  /// No description provided for @bookingsSecNew.
  ///
  /// In en, this message translates to:
  /// **'New requests'**
  String get bookingsSecNew;

  /// No description provided for @bookingsSecUpcoming.
  ///
  /// In en, this message translates to:
  /// **'Upcoming'**
  String get bookingsSecUpcoming;

  /// No description provided for @bookingsSecPast.
  ///
  /// In en, this message translates to:
  /// **'Past'**
  String get bookingsSecPast;

  /// No description provided for @bookingsSwapCtaSub.
  ///
  /// In en, this message translates to:
  /// **'Trade your skills with people near you'**
  String get bookingsSwapCtaSub;

  /// No description provided for @bookingsSwapNeedsAnswer.
  ///
  /// In en, this message translates to:
  /// **'Needs answer'**
  String get bookingsSwapNeedsAnswer;

  /// No description provided for @bookingsSwapDeclined.
  ///
  /// In en, this message translates to:
  /// **'Declined'**
  String get bookingsSwapDeclined;

  /// No description provided for @bookingsSwapProposedToYou.
  ///
  /// In en, this message translates to:
  /// **'Proposed to you'**
  String get bookingsSwapProposedToYou;

  /// No description provided for @bookingsSwapProposedByYou.
  ///
  /// In en, this message translates to:
  /// **'You proposed'**
  String get bookingsSwapProposedByYou;

  /// No description provided for @bookingsSwapYouGive.
  ///
  /// In en, this message translates to:
  /// **'You give'**
  String get bookingsSwapYouGive;

  /// No description provided for @bookingsSwapYouGet.
  ///
  /// In en, this message translates to:
  /// **'You get'**
  String get bookingsSwapYouGet;

  /// No description provided for @bookingsSwapReview.
  ///
  /// In en, this message translates to:
  /// **'Review & answer'**
  String get bookingsSwapReview;

  /// No description provided for @bookingsSwapMyPart.
  ///
  /// In en, this message translates to:
  /// **'My part'**
  String get bookingsSwapMyPart;

  /// No description provided for @bookingsSwapDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get bookingsSwapDone;

  /// No description provided for @bookingsSwapToDo.
  ///
  /// In en, this message translates to:
  /// **'To do'**
  String get bookingsSwapToDo;

  /// No description provided for @bookingsSwapWaitingFor.
  ///
  /// In en, this message translates to:
  /// **'Waiting for {name} to answer'**
  String bookingsSwapWaitingFor(String name);

  /// No description provided for @bookingsHeroPastDue.
  ///
  /// In en, this message translates to:
  /// **'Mark as done'**
  String get bookingsHeroPastDue;

  /// No description provided for @bookingsSecAttention.
  ///
  /// In en, this message translates to:
  /// **'Needs attention'**
  String get bookingsSecAttention;

  /// No description provided for @cancelFreeTitle.
  ///
  /// In en, this message translates to:
  /// **'Cancel for free?'**
  String get cancelFreeTitle;

  /// No description provided for @cancelLateTitle.
  ///
  /// In en, this message translates to:
  /// **'Late cancellation'**
  String get cancelLateTitle;

  /// No description provided for @cancelLateConfirm.
  ///
  /// In en, this message translates to:
  /// **'Cancel anyway'**
  String get cancelLateConfirm;

  /// No description provided for @cancelNotAllowedTitle.
  ///
  /// In en, this message translates to:
  /// **'Can\'t cancel now'**
  String get cancelNotAllowedTitle;

  /// No description provided for @trackCancelledLate.
  ///
  /// In en, this message translates to:
  /// **'Booking cancelled. It was a late cancellation, so the booking fee isn\'t returned.'**
  String get trackCancelledLate;

  /// No description provided for @disputeWhatWrong.
  ///
  /// In en, this message translates to:
  /// **'What went wrong?'**
  String get disputeWhatWrong;

  /// No description provided for @disputeReasonNotProvided.
  ///
  /// In en, this message translates to:
  /// **'Service not provided'**
  String get disputeReasonNotProvided;

  /// No description provided for @disputeReasonNotAsDescribed.
  ///
  /// In en, this message translates to:
  /// **'Not as described'**
  String get disputeReasonNotAsDescribed;

  /// No description provided for @disputeReasonOther.
  ///
  /// In en, this message translates to:
  /// **'Something else'**
  String get disputeReasonOther;

  /// No description provided for @disputeDescribeHint.
  ///
  /// In en, this message translates to:
  /// **'Tell us what happened (at least 10 characters)'**
  String get disputeDescribeHint;

  /// No description provided for @disputeAddPhotos.
  ///
  /// In en, this message translates to:
  /// **'Add photos'**
  String get disputeAddPhotos;

  /// No description provided for @disputeHoldNote.
  ///
  /// In en, this message translates to:
  /// **'Our team looks at both sides and decides, usually within 5 working days. Your booking fee isn\'t taken while it\'s open.'**
  String get disputeHoldNote;

  /// No description provided for @disputeChooseReason.
  ///
  /// In en, this message translates to:
  /// **'Choose what went wrong.'**
  String get disputeChooseReason;

  /// No description provided for @disputeTooShort.
  ///
  /// In en, this message translates to:
  /// **'Please write at least 10 characters.'**
  String get disputeTooShort;

  /// No description provided for @disputeUnderReview.
  ///
  /// In en, this message translates to:
  /// **'Under review'**
  String get disputeUnderReview;

  /// No description provided for @disputeDecided.
  ///
  /// In en, this message translates to:
  /// **'Decided'**
  String get disputeDecided;

  /// No description provided for @disputeYourReport.
  ///
  /// In en, this message translates to:
  /// **'Your report'**
  String get disputeYourReport;

  /// No description provided for @disputeCustomerReport.
  ///
  /// In en, this message translates to:
  /// **'Customer\'s report'**
  String get disputeCustomerReport;

  /// No description provided for @disputeProviderSide.
  ///
  /// In en, this message translates to:
  /// **'Provider\'s side'**
  String get disputeProviderSide;

  /// No description provided for @disputeYourSide.
  ///
  /// In en, this message translates to:
  /// **'Your side'**
  String get disputeYourSide;

  /// No description provided for @disputeNoReplyYet.
  ///
  /// In en, this message translates to:
  /// **'The provider hasn\'t replied yet.'**
  String get disputeNoReplyYet;

  /// No description provided for @disputeAddYourSide.
  ///
  /// In en, this message translates to:
  /// **'Add your side'**
  String get disputeAddYourSide;

  /// No description provided for @disputeReplyHint.
  ///
  /// In en, this message translates to:
  /// **'Explain what happened from your side'**
  String get disputeReplyHint;

  /// No description provided for @disputeSendReply.
  ///
  /// In en, this message translates to:
  /// **'Send reply'**
  String get disputeSendReply;

  /// No description provided for @disputeReplySent.
  ///
  /// In en, this message translates to:
  /// **'Your reply was sent. Our team will decide soon.'**
  String get disputeReplySent;

  /// No description provided for @cancelFreeBody.
  ///
  /// In en, this message translates to:
  /// **'Your booking is more than {hours} hours away, so cancelling is free.'**
  String cancelFreeBody(String hours);

  /// No description provided for @hcTagGeneral.
  ///
  /// In en, this message translates to:
  /// **'General'**
  String get hcTagGeneral;

  /// No description provided for @hcConnecting.
  ///
  /// In en, this message translates to:
  /// **'Connecting to secure server…'**
  String get hcConnecting;

  /// No description provided for @hcFirstLoad.
  ///
  /// In en, this message translates to:
  /// **'This may take a few seconds on first load.'**
  String get hcFirstLoad;

  /// No description provided for @hcSwappable.
  ///
  /// In en, this message translates to:
  /// **'🔄 Swappable'**
  String get hcSwappable;

  /// No description provided for @hcReply.
  ///
  /// In en, this message translates to:
  /// **'Reply'**
  String get hcReply;

  /// No description provided for @hcViewReplies.
  ///
  /// In en, this message translates to:
  /// **'View all replies'**
  String get hcViewReplies;

  /// No description provided for @hcDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get hcDelete;

  /// No description provided for @hcNoPostsYet.
  ///
  /// In en, this message translates to:
  /// **'No posts here yet'**
  String get hcNoPostsYet;

  /// No description provided for @hcShareSomething.
  ///
  /// In en, this message translates to:
  /// **'Share something ✨'**
  String get hcShareSomething;

  /// No description provided for @hcMembers.
  ///
  /// In en, this message translates to:
  /// **'{count} members'**
  String hcMembers(String count);

  /// No description provided for @hcVerifiedHub.
  ///
  /// In en, this message translates to:
  /// **'✓ Verified Hub'**
  String get hcVerifiedHub;

  /// No description provided for @hcDeletePost.
  ///
  /// In en, this message translates to:
  /// **'Delete post'**
  String get hcDeletePost;

  /// No description provided for @hcReportPost.
  ///
  /// In en, this message translates to:
  /// **'Report post'**
  String get hcReportPost;

  /// No description provided for @hcTyping.
  ///
  /// In en, this message translates to:
  /// **'{name} is typing'**
  String hcTyping(String name);

  /// No description provided for @hcEventDate.
  ///
  /// In en, this message translates to:
  /// **'Event date'**
  String get hcEventDate;

  /// No description provided for @hcEventTime.
  ///
  /// In en, this message translates to:
  /// **'Event time'**
  String get hcEventTime;

  /// No description provided for @hcAskEvent.
  ///
  /// In en, this message translates to:
  /// **'Ask a question about this event...'**
  String get hcAskEvent;

  /// No description provided for @hcBook.
  ///
  /// In en, this message translates to:
  /// **'📅 Book'**
  String get hcBook;

  /// No description provided for @hcSwap.
  ///
  /// In en, this message translates to:
  /// **'🤝 Swap'**
  String get hcSwap;

  /// No description provided for @hcTapToView.
  ///
  /// In en, this message translates to:
  /// **'· Tap to view'**
  String get hcTapToView;

  /// No description provided for @hcReportContext.
  ///
  /// In en, this message translates to:
  /// **'Provide more context about this report'**
  String get hcReportContext;

  /// No description provided for @hcActionPlan.
  ///
  /// In en, this message translates to:
  /// **'7-day action plan'**
  String get hcActionPlan;

  /// No description provided for @hcCommunities.
  ///
  /// In en, this message translates to:
  /// **'👥 Communities'**
  String get hcCommunities;

  /// No description provided for @hcCreateNamed.
  ///
  /// In en, this message translates to:
  /// **'Create: {name}'**
  String hcCreateNamed(String name);

  /// No description provided for @hcJoinNamed.
  ///
  /// In en, this message translates to:
  /// **'Join: {name}'**
  String hcJoinNamed(String name);

  /// No description provided for @hcServicesToOffer.
  ///
  /// In en, this message translates to:
  /// **'🔧 Services to offer'**
  String get hcServicesToOffer;

  /// No description provided for @hcTagline.
  ///
  /// In en, this message translates to:
  /// **'...Explore Diversity, Create New Bonds'**
  String get hcTagline;

  /// No description provided for @hcDescribeHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. I want to teach English online'**
  String get hcDescribeHint;

  /// No description provided for @hcNoSwapSure.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you don\'t want to enable Skill Swap?'**
  String get hcNoSwapSure;

  /// No description provided for @hcNotInCatalog.
  ///
  /// In en, this message translates to:
  /// **'This service won\'t appear in your public catalog'**
  String get hcNotInCatalog;

  /// No description provided for @hcInDemand.
  ///
  /// In en, this message translates to:
  /// **'Based on your skills and location, here\'s what\'s in demand right now:'**
  String get hcInDemand;

  /// No description provided for @hcRefresh.
  ///
  /// In en, this message translates to:
  /// **'Refresh'**
  String get hcRefresh;

  /// No description provided for @hcCantFindLong.
  ///
  /// In en, this message translates to:
  /// **'Can\'t find your exact service? Let us know and our team will add it.'**
  String get hcCantFindLong;

  /// No description provided for @hcCategoryName.
  ///
  /// In en, this message translates to:
  /// **'Category name (e.g. Dog walking)'**
  String get hcCategoryName;

  /// No description provided for @hcCategoryDesc.
  ///
  /// In en, this message translates to:
  /// **'Brief description of the service...'**
  String get hcCategoryDesc;

  /// No description provided for @hcSearchService.
  ///
  /// In en, this message translates to:
  /// **'Search e.g. Socket, Cleaning...'**
  String get hcSearchService;

  /// No description provided for @hcCantFind.
  ///
  /// In en, this message translates to:
  /// **'Can\'t find your service? Request it.'**
  String get hcCantFind;

  /// No description provided for @hcBasedOnReviews.
  ///
  /// In en, this message translates to:
  /// **'Reviews: {count}'**
  String hcBasedOnReviews(String count);

  /// No description provided for @hcSwappableServices.
  ///
  /// In en, this message translates to:
  /// **'🔄 Swappable services'**
  String get hcSwappableServices;

  /// No description provided for @hcSwapSkillHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Logo design, guitar lessons…'**
  String get hcSwapSkillHint;

  /// No description provided for @hcCopied.
  ///
  /// In en, this message translates to:
  /// **'📋 Copied to clipboard!'**
  String get hcCopied;

  /// No description provided for @hcSpecificSkill.
  ///
  /// In en, this message translates to:
  /// **'Specific skill in {name}'**
  String hcSpecificSkill(String name);

  /// No description provided for @hcFound.
  ///
  /// In en, this message translates to:
  /// **'Found: {count}'**
  String hcFound(String count);

  /// No description provided for @hcOpenSwap.
  ///
  /// In en, this message translates to:
  /// **'🔄 Open'**
  String get hcOpenSwap;

  /// No description provided for @hcOffDay.
  ///
  /// In en, this message translates to:
  /// **'The provider is off that day.'**
  String get hcOffDay;

  /// No description provided for @hcHours.
  ///
  /// In en, this message translates to:
  /// **'Available hours: {start} - {end}'**
  String hcHours(String start, String end);

  /// No description provided for @cancelLateBodyDirect.
  ///
  /// In en, this message translates to:
  /// **'Your booking starts in less than {hours} hours. The provider will be told right away.'**
  String cancelLateBodyDirect(String hours);

  /// No description provided for @cancelLateBody.
  ///
  /// In en, this message translates to:
  /// **'Your booking starts in less than {hours} hours, so your booking fee ({amount}) won\'t be returned.'**
  String cancelLateBody(String hours, String amount);

  /// No description provided for @disputeReportedOn.
  ///
  /// In en, this message translates to:
  /// **'Reported {date}'**
  String disputeReportedOn(String date);

  /// No description provided for @kycTitle.
  ///
  /// In en, this message translates to:
  /// **'Verify my identity'**
  String get kycTitle;

  /// No description provided for @kycIntroTitle.
  ///
  /// In en, this message translates to:
  /// **'Verify your identity'**
  String get kycIntroTitle;

  /// No description provided for @kycIntroBody.
  ///
  /// In en, this message translates to:
  /// **'Every provider on LifeKit is verified. It takes about 2 minutes and keeps customers safe.'**
  String get kycIntroBody;

  /// No description provided for @kycStepDocument.
  ///
  /// In en, this message translates to:
  /// **'Scan your passport, Georgian ID card or residence permit'**
  String get kycStepDocument;

  /// No description provided for @kycStepSelfie.
  ///
  /// In en, this message translates to:
  /// **'Take a quick live selfie so we can match it to your ID'**
  String get kycStepSelfie;

  /// No description provided for @kycStepPrivacy.
  ///
  /// In en, this message translates to:
  /// **'Your documents go to our verification partner Didit and are only seen by LifeKit staff.'**
  String get kycStepPrivacy;

  /// No description provided for @kycStart.
  ///
  /// In en, this message translates to:
  /// **'Start verification'**
  String get kycStart;

  /// No description provided for @kycContinue.
  ///
  /// In en, this message translates to:
  /// **'Continue verification'**
  String get kycContinue;

  /// No description provided for @kycTryAgain.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get kycTryAgain;

  /// No description provided for @kycCheckResult.
  ///
  /// In en, this message translates to:
  /// **'Check my result'**
  String get kycCheckResult;

  /// No description provided for @kycPendingTitle.
  ///
  /// In en, this message translates to:
  /// **'Almost there'**
  String get kycPendingTitle;

  /// No description provided for @kycPendingBody.
  ///
  /// In en, this message translates to:
  /// **'If you\'ve finished the steps, your result arrives in a few seconds. Otherwise, continue where you left off.'**
  String get kycPendingBody;

  /// No description provided for @kycReviewTitle.
  ///
  /// In en, this message translates to:
  /// **'Being reviewed'**
  String get kycReviewTitle;

  /// No description provided for @kycReviewBody.
  ///
  /// In en, this message translates to:
  /// **'Our team is taking a closer look. We will notify you, usually within 1 working day.'**
  String get kycReviewBody;

  /// No description provided for @kycApprovedTitle.
  ///
  /// In en, this message translates to:
  /// **'Identity verified'**
  String get kycApprovedTitle;

  /// No description provided for @kycApprovedBody.
  ///
  /// In en, this message translates to:
  /// **'Thank you! This step is done.'**
  String get kycApprovedBody;

  /// No description provided for @kycRejectedTitle.
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t verify you'**
  String get kycRejectedTitle;

  /// No description provided for @kycRejectedBody.
  ///
  /// In en, this message translates to:
  /// **'Please try again with good light, your original document (not a copy) and your face clearly visible.'**
  String get kycRejectedBody;

  /// No description provided for @kycWrongDocument.
  ///
  /// In en, this message translates to:
  /// **'Please use your passport, Georgian ID card or residence permit. Driving licences are not accepted.'**
  String get kycWrongDocument;

  /// No description provided for @checksTitle.
  ///
  /// In en, this message translates to:
  /// **'Verification'**
  String get checksTitle;

  /// No description provided for @checksIntro.
  ///
  /// In en, this message translates to:
  /// **'These steps keep LifeKit safe for everyone. Customers need the first three before booking; providers need all of them before their services go live.'**
  String get checksIntro;

  /// No description provided for @checksForEveryone.
  ///
  /// In en, this message translates to:
  /// **'Everyone'**
  String get checksForEveryone;

  /// No description provided for @checksForProviders.
  ///
  /// In en, this message translates to:
  /// **'To offer services'**
  String get checksForProviders;

  /// No description provided for @checksEmail.
  ///
  /// In en, this message translates to:
  /// **'Email confirmed'**
  String get checksEmail;

  /// No description provided for @checksEmailSub.
  ///
  /// In en, this message translates to:
  /// **'Confirmed with the code we emailed you'**
  String get checksEmailSub;

  /// No description provided for @checksPhone.
  ///
  /// In en, this message translates to:
  /// **'Confirm your phone'**
  String get checksPhone;

  /// No description provided for @checksPhoneSub.
  ///
  /// In en, this message translates to:
  /// **'We\'ll text you a 6-digit code'**
  String get checksPhoneSub;

  /// No description provided for @checksPhoneHint.
  ///
  /// In en, this message translates to:
  /// **'Your mobile number with country code. Georgian numbers can start with 5.'**
  String get checksPhoneHint;

  /// No description provided for @checksSendCode.
  ///
  /// In en, this message translates to:
  /// **'Send code'**
  String get checksSendCode;

  /// No description provided for @checksEnterCode.
  ///
  /// In en, this message translates to:
  /// **'Enter the code'**
  String get checksEnterCode;

  /// No description provided for @checksConfirm.
  ///
  /// In en, this message translates to:
  /// **'Confirm'**
  String get checksConfirm;

  /// No description provided for @checksChangeNumber.
  ///
  /// In en, this message translates to:
  /// **'Use a different number'**
  String get checksChangeNumber;

  /// No description provided for @checksPhoneDone.
  ///
  /// In en, this message translates to:
  /// **'Phone confirmed'**
  String get checksPhoneDone;

  /// No description provided for @checksAdultTitle.
  ///
  /// In en, this message translates to:
  /// **'I am 18 or over'**
  String get checksAdultTitle;

  /// No description provided for @checksAdultSub.
  ///
  /// In en, this message translates to:
  /// **'LifeKit is for adults only'**
  String get checksAdultSub;

  /// No description provided for @checksAdultConfirm.
  ///
  /// In en, this message translates to:
  /// **'Please confirm you are 18 years old or over. Accounts of under-18s are closed.'**
  String get checksAdultConfirm;

  /// No description provided for @checksAdultYes.
  ///
  /// In en, this message translates to:
  /// **'Yes, I am 18+'**
  String get checksAdultYes;

  /// No description provided for @checksIdentitySub.
  ///
  /// In en, this message translates to:
  /// **'Scan your ID and take a selfie (2 minutes)'**
  String get checksIdentitySub;

  /// No description provided for @checksReview.
  ///
  /// In en, this message translates to:
  /// **'Approval by the LifeKit team'**
  String get checksReview;

  /// No description provided for @checksReviewSub.
  ///
  /// In en, this message translates to:
  /// **'After the steps above, send your profile for review'**
  String get checksReviewSub;

  /// No description provided for @checksReviewPending.
  ///
  /// In en, this message translates to:
  /// **'Waiting for review — usually 1 working day'**
  String get checksReviewPending;

  /// No description provided for @checksReviewApproved.
  ///
  /// In en, this message translates to:
  /// **'Approved — your services can go live'**
  String get checksReviewApproved;

  /// No description provided for @checksReviewRejected.
  ///
  /// In en, this message translates to:
  /// **'Not approved:'**
  String get checksReviewRejected;

  /// No description provided for @checksSubmit.
  ///
  /// In en, this message translates to:
  /// **'Send for review'**
  String get checksSubmit;

  /// No description provided for @checksSubmittedTitle.
  ///
  /// In en, this message translates to:
  /// **'Sent for review'**
  String get checksSubmittedTitle;

  /// No description provided for @checksSubmittedBody.
  ///
  /// In en, this message translates to:
  /// **'We\'ll let you know as soon as you\'re approved.'**
  String get checksSubmittedBody;

  /// No description provided for @checksPublishBlockedTitle.
  ///
  /// In en, this message translates to:
  /// **'Saved — not live yet'**
  String get checksPublishBlockedTitle;

  /// No description provided for @checksPublishBlockedBody.
  ///
  /// In en, this message translates to:
  /// **'Your service is saved. It goes live once your verification is complete and approved.'**
  String get checksPublishBlockedBody;

  /// No description provided for @checksVerifyNow.
  ///
  /// In en, this message translates to:
  /// **'Verify now'**
  String get checksVerifyNow;

  /// No description provided for @checksLater.
  ///
  /// In en, this message translates to:
  /// **'Later'**
  String get checksLater;

  /// No description provided for @signupAdultCheckbox.
  ///
  /// In en, this message translates to:
  /// **'I confirm I am 18 or over'**
  String get signupAdultCheckbox;

  /// No description provided for @signupAdultRequired.
  ///
  /// In en, this message translates to:
  /// **'Please confirm you are 18 or over.'**
  String get signupAdultRequired;

  /// No description provided for @checksCodeSentTo.
  ///
  /// In en, this message translates to:
  /// **'We sent a 6-digit code to {phone}.'**
  String checksCodeSentTo(String phone);

  /// No description provided for @pcCamera.
  ///
  /// In en, this message translates to:
  /// **'Take a photo'**
  String get pcCamera;

  /// No description provided for @pcGallery.
  ///
  /// In en, this message translates to:
  /// **'Choose from gallery'**
  String get pcGallery;

  /// No description provided for @pcDocPending.
  ///
  /// In en, this message translates to:
  /// **'In review'**
  String get pcDocPending;

  /// No description provided for @pcDocApproved.
  ///
  /// In en, this message translates to:
  /// **'Approved'**
  String get pcDocApproved;

  /// No description provided for @pcDocRejected.
  ///
  /// In en, this message translates to:
  /// **'Not accepted'**
  String get pcDocRejected;

  /// No description provided for @pcDocRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get pcDocRemove;

  /// No description provided for @pcUpload.
  ///
  /// In en, this message translates to:
  /// **'Upload'**
  String get pcUpload;

  /// No description provided for @pcReplace.
  ///
  /// In en, this message translates to:
  /// **'Replace'**
  String get pcReplace;

  /// No description provided for @pcSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved'**
  String get pcSaved;

  /// No description provided for @pcAgreementTitle.
  ///
  /// In en, this message translates to:
  /// **'Provider Agreement'**
  String get pcAgreementTitle;

  /// No description provided for @pcAgreementEnglish.
  ///
  /// In en, this message translates to:
  /// **'The agreement text is in English.'**
  String get pcAgreementEnglish;

  /// No description provided for @pcAgreementAgree.
  ///
  /// In en, this message translates to:
  /// **'I have read and agree to the Provider Agreement'**
  String get pcAgreementAgree;

  /// No description provided for @pcAgreementNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Type your full name'**
  String get pcAgreementNameLabel;

  /// No description provided for @pcAgreementNameHint.
  ///
  /// In en, this message translates to:
  /// **'As it appears on your ID'**
  String get pcAgreementNameHint;

  /// No description provided for @pcAgreementSign.
  ///
  /// In en, this message translates to:
  /// **'Sign agreement'**
  String get pcAgreementSign;

  /// No description provided for @pcAgreementSignedOn.
  ///
  /// In en, this message translates to:
  /// **'You signed version {version} on {date}.'**
  String pcAgreementSignedOn(String version, String date);

  /// No description provided for @pcAgreementViewPdf.
  ///
  /// In en, this message translates to:
  /// **'View signed PDF'**
  String get pcAgreementViewPdf;

  /// No description provided for @pcAgreementDoneTitle.
  ///
  /// In en, this message translates to:
  /// **'Agreement signed'**
  String get pcAgreementDoneTitle;

  /// No description provided for @pcAgreementDoneBody.
  ///
  /// In en, this message translates to:
  /// **'A signed PDF copy is saved to your account.'**
  String get pcAgreementDoneBody;

  /// No description provided for @pcPayoutTitle.
  ///
  /// In en, this message translates to:
  /// **'Bank account for payouts'**
  String get pcPayoutTitle;

  /// No description provided for @pcPayoutIntro.
  ///
  /// In en, this message translates to:
  /// **'You are paid by bank transfer to a Georgian bank account in your own name.'**
  String get pcPayoutIntro;

  /// No description provided for @pcPayoutHolder.
  ///
  /// In en, this message translates to:
  /// **'Account holder name'**
  String get pcPayoutHolder;

  /// No description provided for @pcPayoutIban.
  ///
  /// In en, this message translates to:
  /// **'IBAN'**
  String get pcPayoutIban;

  /// No description provided for @pcPayoutIbanInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid Georgian IBAN (GE + 20 characters)'**
  String get pcPayoutIbanInvalid;

  /// No description provided for @pcPayoutProof.
  ///
  /// In en, this message translates to:
  /// **'Proof the account is yours'**
  String get pcPayoutProof;

  /// No description provided for @pcPayoutProofSub.
  ///
  /// In en, this message translates to:
  /// **'A bank statement or a screenshot from your banking app showing your name and IBAN'**
  String get pcPayoutProofSub;

  /// No description provided for @pcPayoutProofAdd.
  ///
  /// In en, this message translates to:
  /// **'Add photo or screenshot'**
  String get pcPayoutProofAdd;

  /// No description provided for @pcPayoutProofAdded.
  ///
  /// In en, this message translates to:
  /// **'Proof added'**
  String get pcPayoutProofAdded;

  /// No description provided for @pcPayoutSave.
  ///
  /// In en, this message translates to:
  /// **'Save bank account'**
  String get pcPayoutSave;

  /// No description provided for @pcPayoutMismatch.
  ///
  /// In en, this message translates to:
  /// **'The account holder name doesn\'t match the name on your ID. The LifeKit team will check your proof before payouts can start.'**
  String get pcPayoutMismatch;

  /// No description provided for @pcPayoutPending.
  ///
  /// In en, this message translates to:
  /// **'Waiting for approval. Payouts start once it is approved.'**
  String get pcPayoutPending;

  /// No description provided for @pcPayoutApproved.
  ///
  /// In en, this message translates to:
  /// **'Approved. Payouts go to this account.'**
  String get pcPayoutApproved;

  /// No description provided for @pcPayoutRejected.
  ///
  /// In en, this message translates to:
  /// **'Not approved. Check your details and try again.'**
  String get pcPayoutRejected;

  /// No description provided for @pcPayoutChangeNote.
  ///
  /// In en, this message translates to:
  /// **'Changing your account pauses payouts until the new one is approved.'**
  String get pcPayoutChangeNote;

  /// No description provided for @pcDocsTitle.
  ///
  /// In en, this message translates to:
  /// **'Documents'**
  String get pcDocsTitle;

  /// No description provided for @pcNoDocsNeeded.
  ///
  /// In en, this message translates to:
  /// **'Your categories need no extra documents.'**
  String get pcNoDocsNeeded;

  /// No description provided for @pcSkillsTitle.
  ///
  /// In en, this message translates to:
  /// **'Proof of skills'**
  String get pcSkillsTitle;

  /// No description provided for @pcSkillsSub.
  ///
  /// In en, this message translates to:
  /// **'Certificate, licence, portfolio photos or a reference'**
  String get pcSkillsSub;

  /// No description provided for @pcSkillsNoteHint.
  ///
  /// In en, this message translates to:
  /// **'What is it? e.g. Hairdressing diploma'**
  String get pcSkillsNoteHint;

  /// No description provided for @pcCertTitle.
  ///
  /// In en, this message translates to:
  /// **'Certificate of no criminal record'**
  String get pcCertTitle;

  /// No description provided for @pcCertSub.
  ///
  /// In en, this message translates to:
  /// **'From the Public Service Hall, issued within the last 3 months'**
  String get pcCertSub;

  /// No description provided for @pcCertPickDate.
  ///
  /// In en, this message translates to:
  /// **'Date the certificate was issued'**
  String get pcCertPickDate;

  /// No description provided for @pcCertRenew.
  ///
  /// In en, this message translates to:
  /// **'Upload a new certificate'**
  String get pcCertRenew;

  /// No description provided for @pcCertExpires.
  ///
  /// In en, this message translates to:
  /// **'Valid until {date}'**
  String pcCertExpires(String date);

  /// No description provided for @pcCertExpiring.
  ///
  /// In en, this message translates to:
  /// **'Expires on {date}. Upload a new one to keep your listings visible.'**
  String pcCertExpiring(String date);

  /// No description provided for @pcCertExpired.
  ///
  /// In en, this message translates to:
  /// **'Expired. Your listings are hidden until you upload a new one.'**
  String get pcCertExpired;

  /// No description provided for @pcTeachesMinors.
  ///
  /// In en, this message translates to:
  /// **'I teach under-18s'**
  String get pcTeachesMinors;

  /// No description provided for @pcTeachesMinorsSub.
  ///
  /// In en, this message translates to:
  /// **'Tutors who teach children need a certificate of no criminal record'**
  String get pcTeachesMinorsSub;

  /// No description provided for @pcStatementTitle.
  ///
  /// In en, this message translates to:
  /// **'Monthly statement'**
  String get pcStatementTitle;

  /// No description provided for @pcStatementBookings.
  ///
  /// In en, this message translates to:
  /// **'Completed bookings'**
  String get pcStatementBookings;

  /// No description provided for @pcStatementEarned.
  ///
  /// In en, this message translates to:
  /// **'Earned'**
  String get pcStatementEarned;

  /// No description provided for @pcStatementPaidDirect.
  ///
  /// In en, this message translates to:
  /// **'Paid to you directly'**
  String get pcStatementPaidDirect;

  /// No description provided for @pcStatementInApp.
  ///
  /// In en, this message translates to:
  /// **'Paid in the app'**
  String get pcStatementInApp;

  /// No description provided for @pcStatementCommission.
  ///
  /// In en, this message translates to:
  /// **'Commission'**
  String get pcStatementCommission;

  /// No description provided for @pcStatementPaidOut.
  ///
  /// In en, this message translates to:
  /// **'Paid out to you'**
  String get pcStatementPaidOut;

  /// No description provided for @pcStatementWaiting.
  ///
  /// In en, this message translates to:
  /// **'Waiting to be paid'**
  String get pcStatementWaiting;

  /// No description provided for @pcStatementPayouts.
  ///
  /// In en, this message translates to:
  /// **'Payouts'**
  String get pcStatementPayouts;

  /// No description provided for @pcStatementEmpty.
  ///
  /// In en, this message translates to:
  /// **'No completed bookings this month'**
  String get pcStatementEmpty;

  /// No description provided for @pcPayoutSent.
  ///
  /// In en, this message translates to:
  /// **'Sent'**
  String get pcPayoutSent;

  /// No description provided for @pcPayoutHeld.
  ///
  /// In en, this message translates to:
  /// **'On hold'**
  String get pcPayoutHeld;

  /// No description provided for @pcPayoutReady.
  ///
  /// In en, this message translates to:
  /// **'Being sent'**
  String get pcPayoutReady;

  /// No description provided for @checksSkills.
  ///
  /// In en, this message translates to:
  /// **'Proof of skills'**
  String get checksSkills;

  /// No description provided for @checksAgreementSub.
  ///
  /// In en, this message translates to:
  /// **'Read and sign it in the app'**
  String get checksAgreementSub;

  /// No description provided for @checksAgreementNew.
  ///
  /// In en, this message translates to:
  /// **'A new version needs your signature'**
  String get checksAgreementNew;

  /// No description provided for @checksPayoutSub.
  ///
  /// In en, this message translates to:
  /// **'For payouts, in your own name'**
  String get checksPayoutSub;

  /// No description provided for @checksPayoutMismatch.
  ///
  /// In en, this message translates to:
  /// **'Name doesn\'t match your ID — waiting for review'**
  String get checksPayoutMismatch;

  /// No description provided for @listingDraft.
  ///
  /// In en, this message translates to:
  /// **'Draft'**
  String get listingDraft;

  /// No description provided for @listingInReview.
  ///
  /// In en, this message translates to:
  /// **'In review'**
  String get listingInReview;

  /// No description provided for @listingRejected.
  ///
  /// In en, this message translates to:
  /// **'Rejected'**
  String get listingRejected;

  /// No description provided for @listingActive.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get listingActive;

  /// No description provided for @listingHidden.
  ///
  /// In en, this message translates to:
  /// **'Hidden'**
  String get listingHidden;

  /// No description provided for @listingChangesInReview.
  ///
  /// In en, this message translates to:
  /// **'Changes in review'**
  String get listingChangesInReview;

  /// No description provided for @listingSentForReview.
  ///
  /// In en, this message translates to:
  /// **'Saved. It goes live once LifeKit approves it.'**
  String get listingSentForReview;

  /// No description provided for @listingReport.
  ///
  /// In en, this message translates to:
  /// **'Report listing'**
  String get listingReport;

  /// No description provided for @otpInvalidOrExpired.
  ///
  /// In en, this message translates to:
  /// **'That code is wrong or has expired. Check it or tap Resend.'**
  String get otpInvalidOrExpired;

  /// No description provided for @providerReviewsCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 review} other{{count} reviews}}'**
  String providerReviewsCount(int count);

  /// No description provided for @tierProTrial.
  ///
  /// In en, this message translates to:
  /// **'Plus trial'**
  String get tierProTrial;

  /// No description provided for @profileFoundingMember.
  ///
  /// In en, this message translates to:
  /// **'🌟 Founding Member'**
  String get profileFoundingMember;

  /// No description provided for @nationalityLabel.
  ///
  /// In en, this message translates to:
  /// **'Nationality'**
  String get nationalityLabel;

  /// No description provided for @nationalityChoose.
  ///
  /// In en, this message translates to:
  /// **'Choose your nationality'**
  String get nationalityChoose;

  /// No description provided for @nationalityHint.
  ///
  /// In en, this message translates to:
  /// **'Shown as a flag on your profile and your listings.'**
  String get nationalityHint;

  /// No description provided for @nationalitySearch.
  ///
  /// In en, this message translates to:
  /// **'Search country'**
  String get nationalitySearch;

  /// No description provided for @nationalityClear.
  ///
  /// In en, this message translates to:
  /// **'Remove nationality'**
  String get nationalityClear;

  /// No description provided for @profileToolPlans.
  ///
  /// In en, this message translates to:
  /// **'Plans'**
  String get profileToolPlans;

  /// No description provided for @profileBecomeProviderTitle.
  ///
  /// In en, this message translates to:
  /// **'Offer your skills on LifeKit'**
  String get profileBecomeProviderTitle;

  /// No description provided for @profileBecomeProviderBody.
  ///
  /// In en, this message translates to:
  /// **'Become a provider to list services, get bookings and unlock business tools.'**
  String get profileBecomeProviderBody;

  /// No description provided for @profileBecomeProviderCta.
  ///
  /// In en, this message translates to:
  /// **'Get started'**
  String get profileBecomeProviderCta;

  /// No description provided for @subscriptionComingSoon.
  ///
  /// In en, this message translates to:
  /// **'Coming soon'**
  String get subscriptionComingSoon;

  /// No description provided for @subscriptionComingSoonNote.
  ///
  /// In en, this message translates to:
  /// **'Paid plans open soon. You\'re on the free plan for now, and we\'ll notify you as soon as you can upgrade.'**
  String get subscriptionComingSoonNote;

  /// No description provided for @groupHubLimitBody.
  ///
  /// In en, this message translates to:
  /// **'You\'re trying to join \"{name}\" but you\'ve reached your community limit. Upgrade to join more communities.'**
  String groupHubLimitBody(String name);

  /// No description provided for @providerChatInfoTitle.
  ///
  /// In en, this message translates to:
  /// **'Message {name}'**
  String providerChatInfoTitle(String name);

  /// No description provided for @providerChatInfoBody.
  ///
  /// In en, this message translates to:
  /// **'Chat opens once you book. Send a booking request and you can talk about the details before the provider accepts.'**
  String get providerChatInfoBody;

  /// No description provided for @providerChatInfoOpenChats.
  ///
  /// In en, this message translates to:
  /// **'Go to my chats'**
  String get providerChatInfoOpenChats;

  /// No description provided for @cartBrowseServices.
  ///
  /// In en, this message translates to:
  /// **'Browse services'**
  String get cartBrowseServices;

  /// No description provided for @cartItemsCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 item} other{{count} items}}'**
  String cartItemsCount(int count);

  /// No description provided for @providerIntroTitle.
  ///
  /// In en, this message translates to:
  /// **'Become a provider'**
  String get providerIntroTitle;

  /// No description provided for @providerIntroSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Turn your skills into bookings. It\'s free to start, and you keep using LifeKit as a customer too.'**
  String get providerIntroSubtitle;

  /// No description provided for @providerIntroPoint1.
  ///
  /// In en, this message translates to:
  /// **'List your services with your own prices and availability.'**
  String get providerIntroPoint1;

  /// No description provided for @providerIntroPoint2.
  ///
  /// In en, this message translates to:
  /// **'Get booking requests, chat with customers and get paid directly by them.'**
  String get providerIntroPoint2;

  /// No description provided for @providerIntroPoint3.
  ///
  /// In en, this message translates to:
  /// **'Your profile, communities and settings stay exactly as they are.'**
  String get providerIntroPoint3;

  /// No description provided for @providerIntroContinue.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get providerIntroContinue;

  /// No description provided for @serviceNewTitle.
  ///
  /// In en, this message translates to:
  /// **'New service'**
  String get serviceNewTitle;

  /// No description provided for @serviceEditsRemaining.
  ///
  /// In en, this message translates to:
  /// **'Edits left: {remaining} of {max}'**
  String serviceEditsRemaining(int remaining, int max);

  /// No description provided for @servicesCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 service} other{{count} services}}'**
  String servicesCount(int count);

  /// No description provided for @trialDaysLeftShort.
  ///
  /// In en, this message translates to:
  /// **'days left'**
  String get trialDaysLeftShort;

  /// No description provided for @helpHeroTitle.
  ///
  /// In en, this message translates to:
  /// **'How can we help?'**
  String get helpHeroTitle;

  /// No description provided for @helpHeroSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Find a quick answer below, or write to our team. We usually reply within a day.'**
  String get helpHeroSubtitle;

  /// No description provided for @helpFaqTitle.
  ///
  /// In en, this message translates to:
  /// **'Common questions'**
  String get helpFaqTitle;

  /// No description provided for @helpFaqPayQuestion.
  ///
  /// In en, this message translates to:
  /// **'How do I pay for a service?'**
  String get helpFaqPayQuestion;

  /// No description provided for @helpFaqPayAnswer.
  ///
  /// In en, this message translates to:
  /// **'You pay the service price directly to the provider, in cash or by bank transfer. LifeKit only charges a small booking fee: it\'s held on your card when you book and taken when the service is completed. Never send money to anyone in chat before a booking is confirmed.'**
  String get helpFaqPayAnswer;

  /// No description provided for @helpFaqProviderQuestion.
  ///
  /// In en, this message translates to:
  /// **'How do I offer my services?'**
  String get helpFaqProviderQuestion;

  /// No description provided for @helpFaqProviderAnswer.
  ///
  /// In en, this message translates to:
  /// **'Go to Profile and tap Become a provider. Add your first service with photos, a clear description and a price in lari, then set your weekly availability so customers can book you.'**
  String get helpFaqProviderAnswer;

  /// No description provided for @helpFaqVerifyQuestion.
  ///
  /// In en, this message translates to:
  /// **'What does the verified badge mean?'**
  String get helpFaqVerifyQuestion;

  /// No description provided for @helpFaqVerifyAnswer.
  ///
  /// In en, this message translates to:
  /// **'A verified provider has confirmed their identity with LifeKit. Providers can start verification from Profile → Business Tools → Verification.'**
  String get helpFaqVerifyAnswer;

  /// No description provided for @helpFaqSafetyQuestion.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong. What should I do?'**
  String get helpFaqSafetyQuestion;

  /// No description provided for @helpFaqSafetyAnswer.
  ///
  /// In en, this message translates to:
  /// **'Open the booking and report a problem, or contact support here. You can also block a user from their profile. If you\'re ever in danger, call 112 first.'**
  String get helpFaqSafetyAnswer;

  /// No description provided for @dashIncomeAnalytics.
  ///
  /// In en, this message translates to:
  /// **'Income'**
  String get dashIncomeAnalytics;

  /// No description provided for @dashAddService.
  ///
  /// In en, this message translates to:
  /// **'Add\nservice'**
  String get dashAddService;

  /// No description provided for @dashMyServices.
  ///
  /// In en, this message translates to:
  /// **'My\nservices'**
  String get dashMyServices;

  /// No description provided for @dashBookings.
  ///
  /// In en, this message translates to:
  /// **'Bookings'**
  String get dashBookings;

  /// No description provided for @helpSheetSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Tell us what happened. We\'ll reply here in My Tickets and by email.'**
  String get helpSheetSubtitle;

  /// No description provided for @exploreViewProfile.
  ///
  /// In en, this message translates to:
  /// **'View profile'**
  String get exploreViewProfile;

  /// No description provided for @chatsEmptyHint.
  ///
  /// In en, this message translates to:
  /// **'A chat opens when you book a service or message a provider from their page.'**
  String get chatsEmptyHint;

  /// No description provided for @swapOnlyPrice.
  ///
  /// In en, this message translates to:
  /// **'Swap only'**
  String get swapOnlyPrice;

  /// No description provided for @cartSubtotal.
  ///
  /// In en, this message translates to:
  /// **'Subtotal'**
  String get cartSubtotal;

  /// No description provided for @cartFeeAtCheckout.
  ///
  /// In en, this message translates to:
  /// **'Service fee shown at checkout'**
  String get cartFeeAtCheckout;

  /// No description provided for @planLimitBody.
  ///
  /// In en, this message translates to:
  /// **'Your plan includes a set number of services. Edit or remove one to add another, or check the plans to see what\'s coming.'**
  String get planLimitBody;

  /// No description provided for @trackDeclineTitle.
  ///
  /// In en, this message translates to:
  /// **'Decline this request?'**
  String get trackDeclineTitle;

  /// No description provided for @trackDeclineBody.
  ///
  /// In en, this message translates to:
  /// **'The client will be told you can\'t take it. This can\'t be undone.'**
  String get trackDeclineBody;

  /// No description provided for @chatBannerNow.
  ///
  /// In en, this message translates to:
  /// **'Service is happening today!'**
  String get chatBannerNow;

  /// No description provided for @chatBannerTodayAt.
  ///
  /// In en, this message translates to:
  /// **'Service is today at {time}'**
  String chatBannerTodayAt(String time);

  /// No description provided for @chatBannerTomorrow.
  ///
  /// In en, this message translates to:
  /// **'Service is tomorrow'**
  String get chatBannerTomorrow;

  /// No description provided for @chatBannerInTwoDays.
  ///
  /// In en, this message translates to:
  /// **'Service is in 2 days'**
  String get chatBannerInTwoDays;

  /// No description provided for @chatQuickWhere.
  ///
  /// In en, this message translates to:
  /// **'Where should we meet?'**
  String get chatQuickWhere;

  /// No description provided for @chatQuickOnMyWay.
  ///
  /// In en, this message translates to:
  /// **'I\'m on my way!'**
  String get chatQuickOnMyWay;

  /// No description provided for @chatQuickSeeYou.
  ///
  /// In en, this message translates to:
  /// **'See you then!'**
  String get chatQuickSeeYou;

  /// No description provided for @plansTitle.
  ///
  /// In en, this message translates to:
  /// **'Choose your plan'**
  String get plansTitle;

  /// No description provided for @plansHeroTitle.
  ///
  /// In en, this message translates to:
  /// **'Plans that grow with you'**
  String get plansHeroTitle;

  /// No description provided for @plansHeroSub.
  ///
  /// In en, this message translates to:
  /// **'Start free. Upgrade only when LifeKit is doing more for you.'**
  String get plansHeroSub;

  /// No description provided for @plansSideNewcomer.
  ///
  /// In en, this message translates to:
  /// **'I\'m new here'**
  String get plansSideNewcomer;

  /// No description provided for @plansSideHelper.
  ///
  /// In en, this message translates to:
  /// **'I\'m a Helper'**
  String get plansSideHelper;

  /// No description provided for @plansMonthly.
  ///
  /// In en, this message translates to:
  /// **'Monthly'**
  String get plansMonthly;

  /// No description provided for @plansYearly.
  ///
  /// In en, this message translates to:
  /// **'Yearly'**
  String get plansYearly;

  /// No description provided for @plansFreeMonths.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 month free} other{{count} months free}}'**
  String plansFreeMonths(int count);

  /// No description provided for @plansPerMonth.
  ///
  /// In en, this message translates to:
  /// **'/ month'**
  String get plansPerMonth;

  /// No description provided for @plansPerYear.
  ///
  /// In en, this message translates to:
  /// **'/ year'**
  String get plansPerYear;

  /// No description provided for @plansFreeForever.
  ///
  /// In en, this message translates to:
  /// **'Free forever'**
  String get plansFreeForever;

  /// No description provided for @plansPopular.
  ///
  /// In en, this message translates to:
  /// **'Most popular'**
  String get plansPopular;

  /// No description provided for @plansIncludesPlus.
  ///
  /// In en, this message translates to:
  /// **'LifeKit Plus included'**
  String get plansIncludesPlus;

  /// No description provided for @plansYourPlan.
  ///
  /// In en, this message translates to:
  /// **'Your plan'**
  String get plansYourPlan;

  /// No description provided for @plansComingSoon.
  ///
  /// In en, this message translates to:
  /// **'Coming soon'**
  String get plansComingSoon;

  /// No description provided for @plansGetPlan.
  ///
  /// In en, this message translates to:
  /// **'Get {name}'**
  String plansGetPlan(String name);

  /// No description provided for @plansComingSoonBanner.
  ///
  /// In en, this message translates to:
  /// **'Paid plans are coming soon. Everything on Free is yours today, no card needed.'**
  String get plansComingSoonBanner;

  /// No description provided for @plansNameLifekitFree.
  ///
  /// In en, this message translates to:
  /// **'LifeKit Free'**
  String get plansNameLifekitFree;

  /// No description provided for @plansNameLifekitPlus.
  ///
  /// In en, this message translates to:
  /// **'LifeKit Plus'**
  String get plansNameLifekitPlus;

  /// No description provided for @plansNameHelperFree.
  ///
  /// In en, this message translates to:
  /// **'Helper Free'**
  String get plansNameHelperFree;

  /// No description provided for @plansNameHelperPlus.
  ///
  /// In en, this message translates to:
  /// **'Helper Plus'**
  String get plansNameHelperPlus;

  /// No description provided for @plansNameHelperPro.
  ///
  /// In en, this message translates to:
  /// **'Helper Pro'**
  String get plansNameHelperPro;

  /// No description provided for @plansTagLifekitFree.
  ///
  /// In en, this message translates to:
  /// **'Everything you need to settle in'**
  String get plansTagLifekitFree;

  /// No description provided for @plansTagLifekitPlus.
  ///
  /// In en, this message translates to:
  /// **'Your personal guide to life in Georgia'**
  String get plansTagLifekitPlus;

  /// No description provided for @plansTagHelperFree.
  ///
  /// In en, this message translates to:
  /// **'Start getting booked'**
  String get plansTagHelperFree;

  /// No description provided for @plansTagHelperPlus.
  ///
  /// In en, this message translates to:
  /// **'Grow with more listings'**
  String get plansTagHelperPlus;

  /// No description provided for @plansTagHelperPro.
  ///
  /// In en, this message translates to:
  /// **'Go all in, no limits'**
  String get plansTagHelperPro;

  /// No description provided for @plansListings.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 listing} other{{count} listings}}'**
  String plansListings(int count);

  /// No description provided for @plansListingsUnlimited.
  ///
  /// In en, this message translates to:
  /// **'Unlimited listings'**
  String get plansListingsUnlimited;

  /// No description provided for @plansGroupsCreate.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Create 1 group} other{Create up to {count} groups}}'**
  String plansGroupsCreate(int count);

  /// No description provided for @plansFeatGracyLimited.
  ///
  /// In en, this message translates to:
  /// **'Gracy, your AI helper (daily limit)'**
  String get plansFeatGracyLimited;

  /// No description provided for @plansFeatGracyUnlimited.
  ///
  /// In en, this message translates to:
  /// **'Unlimited Gracy'**
  String get plansFeatGracyUnlimited;

  /// No description provided for @plansFeatJoinGroups.
  ///
  /// In en, this message translates to:
  /// **'Join any group'**
  String get plansFeatJoinGroups;

  /// No description provided for @plansFeatBookHelpers.
  ///
  /// In en, this message translates to:
  /// **'Book trusted Helpers'**
  String get plansFeatBookHelpers;

  /// No description provided for @plansFeatSkillSwap.
  ///
  /// In en, this message translates to:
  /// **'Skill Swap'**
  String get plansFeatSkillSwap;

  /// No description provided for @plansFeatExplorePlaces.
  ///
  /// In en, this message translates to:
  /// **'Explore places'**
  String get plansFeatExplorePlaces;

  /// No description provided for @plansFeatUnlimitedGroups.
  ///
  /// In en, this message translates to:
  /// **'Create unlimited groups'**
  String get plansFeatUnlimitedGroups;

  /// No description provided for @plansFeatCommunity.
  ///
  /// In en, this message translates to:
  /// **'Helper community access'**
  String get plansFeatCommunity;

  /// No description provided for @plansFeatHelperProfile.
  ///
  /// In en, this message translates to:
  /// **'Your own Helper profile'**
  String get plansFeatHelperProfile;

  /// No description provided for @plansFeatReviews.
  ///
  /// In en, this message translates to:
  /// **'Collect reviews'**
  String get plansFeatReviews;

  /// No description provided for @plansFeatGracyListings.
  ///
  /// In en, this message translates to:
  /// **'Gracy helps write listings and set prices'**
  String get plansFeatGracyListings;

  /// No description provided for @plansFeatFeaturedSpot.
  ///
  /// In en, this message translates to:
  /// **'Featured spot in your category'**
  String get plansFeatFeaturedSpot;

  /// No description provided for @plansFeatLifekitPlusIncluded.
  ///
  /// In en, this message translates to:
  /// **'Everything in LifeKit Plus'**
  String get plansFeatLifekitPlusIncluded;

  /// No description provided for @plansEverythingIn.
  ///
  /// In en, this message translates to:
  /// **'Everything in {name}, plus:'**
  String plansEverythingIn(String name);

  /// No description provided for @plansAlwaysFreeTitle.
  ///
  /// In en, this message translates to:
  /// **'Always free, on every plan'**
  String get plansAlwaysFreeTitle;

  /// No description provided for @plansAlwaysVerification.
  ///
  /// In en, this message translates to:
  /// **'ID verification'**
  String get plansAlwaysVerification;

  /// No description provided for @plansAlwaysReviews.
  ///
  /// In en, this message translates to:
  /// **'Honest reviews'**
  String get plansAlwaysReviews;

  /// No description provided for @plansAlwaysFairPrice.
  ///
  /// In en, this message translates to:
  /// **'Fair price checks'**
  String get plansAlwaysFairPrice;

  /// No description provided for @plansFeeNote.
  ///
  /// In en, this message translates to:
  /// **'Customers pay a {percent}% service fee at checkout. It\'s separate from these plans and applies on every plan.'**
  String plansFeeNote(String percent);

  /// No description provided for @plansYearlyBilled.
  ///
  /// In en, this message translates to:
  /// **'{amount} billed once a year'**
  String plansYearlyBilled(String amount);

  /// No description provided for @plansTrialNote.
  ///
  /// In en, this message translates to:
  /// **'Launch gift: you have Helper Plus for free until {date}.'**
  String plansTrialNote(String date);

  /// No description provided for @proSwitchCardTitle.
  ///
  /// In en, this message translates to:
  /// **'Switch to a professional account'**
  String get proSwitchCardTitle;

  /// No description provided for @proSwitchCardBody.
  ///
  /// In en, this message translates to:
  /// **'Offer your skills and get booked by people nearby. It\'s free to start.'**
  String get proSwitchCardBody;

  /// No description provided for @proSwitchCardCta.
  ///
  /// In en, this message translates to:
  /// **'Let\'s go'**
  String get proSwitchCardCta;

  /// No description provided for @proSwitchBadge.
  ///
  /// In en, this message translates to:
  /// **'Free to start'**
  String get proSwitchBadge;

  /// No description provided for @proSwitchTitle.
  ///
  /// In en, this message translates to:
  /// **'Turn your skills into income'**
  String get proSwitchTitle;

  /// No description provided for @proSwitchSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Switch to a professional account in under a minute. It\'s free, and you keep booking like before.'**
  String get proSwitchSubtitle;

  /// No description provided for @proSwitchBenefit1Title.
  ///
  /// In en, this message translates to:
  /// **'Get booked by people nearby'**
  String get proSwitchBenefit1Title;

  /// No description provided for @proSwitchBenefit1Body.
  ///
  /// In en, this message translates to:
  /// **'Locals and newcomers in Tbilisi find you by what you do.'**
  String get proSwitchBenefit1Body;

  /// No description provided for @proSwitchBenefit2Title.
  ///
  /// In en, this message translates to:
  /// **'A clear, fair commission'**
  String get proSwitchBenefit2Title;

  /// No description provided for @proSwitchBenefit2Body.
  ///
  /// In en, this message translates to:
  /// **'{percent}% on each successful booking. We\'ll tell you well before it changes.'**
  String proSwitchBenefit2Body(String percent);

  /// No description provided for @proSwitchBenefit3Title.
  ///
  /// In en, this message translates to:
  /// **'You\'re in charge'**
  String get proSwitchBenefit3Title;

  /// No description provided for @proSwitchBenefit3Body.
  ///
  /// In en, this message translates to:
  /// **'Set your prices, your hours and which requests you accept.'**
  String get proSwitchBenefit3Body;

  /// No description provided for @proSwitchHowTitle.
  ///
  /// In en, this message translates to:
  /// **'How it works'**
  String get proSwitchHowTitle;

  /// No description provided for @proSwitchStep1.
  ///
  /// In en, this message translates to:
  /// **'Create your first listing'**
  String get proSwitchStep1;

  /// No description provided for @proSwitchStep2.
  ///
  /// In en, this message translates to:
  /// **'Verify your ID in about 2 minutes'**
  String get proSwitchStep2;

  /// No description provided for @proSwitchStep3.
  ///
  /// In en, this message translates to:
  /// **'Accept requests and get paid'**
  String get proSwitchStep3;

  /// No description provided for @proSwitchPlanNote.
  ///
  /// In en, this message translates to:
  /// **'You start on Helper Free. Upgrade any time for more listings.'**
  String get proSwitchPlanNote;

  /// No description provided for @proSwitchSeePlans.
  ///
  /// In en, this message translates to:
  /// **'See plans'**
  String get proSwitchSeePlans;

  /// No description provided for @proSwitchCta.
  ///
  /// In en, this message translates to:
  /// **'Switch to professional'**
  String get proSwitchCta;

  /// No description provided for @proSwitchDoneTitle.
  ///
  /// In en, this message translates to:
  /// **'You\'re a Helper now!'**
  String get proSwitchDoneTitle;

  /// No description provided for @proSwitchDoneBody.
  ///
  /// In en, this message translates to:
  /// **'Let\'s create your first listing so people can book you.'**
  String get proSwitchDoneBody;

  /// No description provided for @proSwitchDoneCta.
  ///
  /// In en, this message translates to:
  /// **'Create my first listing'**
  String get proSwitchDoneCta;

  /// No description provided for @proAccountBadge.
  ///
  /// In en, this message translates to:
  /// **'Professional'**
  String get proAccountBadge;

  /// No description provided for @cgFillAll.
  ///
  /// In en, this message translates to:
  /// **'Please add a name and a description.'**
  String get cgFillAll;

  /// No description provided for @cgSafety.
  ///
  /// In en, this message translates to:
  /// **'For everyone\'s safety, contact details and outside payment words aren\'t allowed here.'**
  String get cgSafety;

  /// No description provided for @cgCreated.
  ///
  /// In en, this message translates to:
  /// **'Your group is live!'**
  String get cgCreated;

  /// No description provided for @cgLimitTitle.
  ///
  /// In en, this message translates to:
  /// **'You\'ve reached your group limit'**
  String get cgLimitTitle;

  /// No description provided for @cgLimitBody.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{LifeKit Free lets you create 1 group.} other{LifeKit Free lets you create up to {count} groups.}} Joining groups is always unlimited, and LifeKit Plus removes this limit.'**
  String cgLimitBody(int count);

  /// No description provided for @cgLimitOk.
  ///
  /// In en, this message translates to:
  /// **'Got it'**
  String get cgLimitOk;

  /// No description provided for @checkoutBankFee.
  ///
  /// In en, this message translates to:
  /// **'Bank fee ({percent}%)'**
  String checkoutBankFee(String percent);

  /// No description provided for @plansBankNote.
  ///
  /// In en, this message translates to:
  /// **'When paying by card in the app, the bank\'s {percent}% fee is added at checkout too.'**
  String plansBankNote(String percent);

  /// No description provided for @plansCommissionNote.
  ///
  /// In en, this message translates to:
  /// **'Helpers pay {percent}% commission on each successful booking, on every plan.'**
  String plansCommissionNote(String percent);

  /// No description provided for @listingPlanPaused.
  ///
  /// In en, this message translates to:
  /// **'Paused (plan)'**
  String get listingPlanPaused;

  /// No description provided for @planPausedTitle.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 listing is paused} other{{count} listings are paused}}'**
  String planPausedTitle(int count);

  /// No description provided for @planPausedBody.
  ///
  /// In en, this message translates to:
  /// **'{limit, plural, =1{Your plan includes 1 live listing.} other{Your plan includes {limit} live listings.}} Nothing is deleted: choose which stay live, or upgrade to bring them all back.'**
  String planPausedBody(int limit);

  /// No description provided for @planPausedChoose.
  ///
  /// In en, this message translates to:
  /// **'Choose live listings'**
  String get planPausedChoose;

  /// No description provided for @planChooseTitle.
  ///
  /// In en, this message translates to:
  /// **'Which listings stay live?'**
  String get planChooseTitle;

  /// No description provided for @planChooseCount.
  ///
  /// In en, this message translates to:
  /// **'{selected} of {limit} selected'**
  String planChooseCount(int selected, int limit);

  /// No description provided for @planChooseSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get planChooseSave;

  /// No description provided for @planChooseSaved.
  ///
  /// In en, this message translates to:
  /// **'Done! Your live listings are updated.'**
  String get planChooseSaved;

  /// No description provided for @chatMarkedDone.
  ///
  /// In en, this message translates to:
  /// **'Marked as done! We will ask the client to confirm.'**
  String get chatMarkedDone;

  /// No description provided for @grpJoinFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t join. Please try again.'**
  String get grpJoinFailed;

  /// No description provided for @grpNoServicesYet.
  ///
  /// In en, this message translates to:
  /// **'You don\'t have any services yet. Create one first!'**
  String get grpNoServicesYet;

  /// No description provided for @grpServicesLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load your services.'**
  String get grpServicesLoadFailed;

  /// No description provided for @grpDeleteFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t delete. Please try again.'**
  String get grpDeleteFailed;

  /// No description provided for @reportSubmitted.
  ///
  /// In en, this message translates to:
  /// **'Thanks. Your report was sent to our team.'**
  String get reportSubmitted;

  /// No description provided for @svcSharedToFeed.
  ///
  /// In en, this message translates to:
  /// **'Shared to the feed!'**
  String get svcSharedToFeed;

  /// No description provided for @svcShareFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t share to the feed. Please try again.'**
  String get svcShareFailed;

  /// No description provided for @plansIncludedForAll.
  ///
  /// In en, this message translates to:
  /// **'Included for everyone'**
  String get plansIncludedForAll;

  /// No description provided for @searchResultsFor.
  ///
  /// In en, this message translates to:
  /// **'Results for “{query}”'**
  String searchResultsFor(String query);

  /// No description provided for @searchOffers.
  ///
  /// In en, this message translates to:
  /// **'Offers “{query}”'**
  String searchOffers(String query);

  /// No description provided for @searchYouSuffix.
  ///
  /// In en, this message translates to:
  /// **'{name} (you)'**
  String searchYouSuffix(String name);

  /// No description provided for @eventsNoneUpcomingTitle.
  ///
  /// In en, this message translates to:
  /// **'No upcoming events yet'**
  String get eventsNoneUpcomingTitle;

  /// No description provided for @eventsNoneUpcomingBody.
  ///
  /// In en, this message translates to:
  /// **'New things to do in Tbilisi are on the way. Check back soon!'**
  String get eventsNoneUpcomingBody;

  /// No description provided for @gsNameEmpty.
  ///
  /// In en, this message translates to:
  /// **'Group name can\'t be empty'**
  String get gsNameEmpty;

  /// No description provided for @gsSaved.
  ///
  /// In en, this message translates to:
  /// **'Changes saved'**
  String get gsSaved;

  /// No description provided for @gsLeft.
  ///
  /// In en, this message translates to:
  /// **'You left the group'**
  String get gsLeft;

  /// No description provided for @gsDeleted.
  ///
  /// In en, this message translates to:
  /// **'Group deleted'**
  String get gsDeleted;

  /// No description provided for @gsAdminGranted.
  ///
  /// In en, this message translates to:
  /// **'Admin role granted'**
  String get gsAdminGranted;

  /// No description provided for @gsAdminRemoved.
  ///
  /// In en, this message translates to:
  /// **'Admin role removed'**
  String get gsAdminRemoved;

  /// No description provided for @gsRoleFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t update the role'**
  String get gsRoleFailed;

  /// No description provided for @gsMemberRemoved.
  ///
  /// In en, this message translates to:
  /// **'Member removed'**
  String get gsMemberRemoved;

  /// No description provided for @gsRemoveFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t remove the member'**
  String get gsRemoveFailed;

  /// No description provided for @gsShareInvite.
  ///
  /// In en, this message translates to:
  /// **'Invite people'**
  String get gsShareInvite;

  /// No description provided for @gsShareInviteSub.
  ///
  /// In en, this message translates to:
  /// **'Share this group with friends'**
  String get gsShareInviteSub;

  /// No description provided for @gsInviteText.
  ///
  /// In en, this message translates to:
  /// **'Join my group “{name}” on LifeKit: {link}'**
  String gsInviteText(String name, String link);

  /// No description provided for @gsLeaveTitle.
  ///
  /// In en, this message translates to:
  /// **'Leave this group?'**
  String get gsLeaveTitle;

  /// No description provided for @gsLeaveBody.
  ///
  /// In en, this message translates to:
  /// **'You\'ll lose access to this group and its posts.'**
  String get gsLeaveBody;

  /// No description provided for @gsLeaveCta.
  ///
  /// In en, this message translates to:
  /// **'Leave'**
  String get gsLeaveCta;

  /// No description provided for @gsDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete this group?'**
  String get gsDeleteTitle;

  /// No description provided for @gsDeleteBody.
  ///
  /// In en, this message translates to:
  /// **'This permanently removes all posts, members and content. It can\'t be undone.'**
  String get gsDeleteBody;

  /// No description provided for @gsDeleteCta.
  ///
  /// In en, this message translates to:
  /// **'Delete forever'**
  String get gsDeleteCta;

  /// No description provided for @gsMakeAdmin.
  ///
  /// In en, this message translates to:
  /// **'Make admin'**
  String get gsMakeAdmin;

  /// No description provided for @gsRemoveAdmin.
  ///
  /// In en, this message translates to:
  /// **'Remove admin'**
  String get gsRemoveAdmin;

  /// No description provided for @gsRemoveFromGroup.
  ///
  /// In en, this message translates to:
  /// **'Remove from group'**
  String get gsRemoveFromGroup;

  /// No description provided for @gsRemoveTitle.
  ///
  /// In en, this message translates to:
  /// **'Remove {name}?'**
  String gsRemoveTitle(String name);

  /// No description provided for @gsRemoveBody.
  ///
  /// In en, this message translates to:
  /// **'They\'ll be removed from the group right away.'**
  String get gsRemoveBody;

  /// No description provided for @gsRemoveCta.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get gsRemoveCta;

  /// No description provided for @gsThisMember.
  ///
  /// In en, this message translates to:
  /// **'this member'**
  String get gsThisMember;

  /// No description provided for @gsMember.
  ///
  /// In en, this message translates to:
  /// **'Member'**
  String get gsMember;

  /// No description provided for @gsSecPrivacy.
  ///
  /// In en, this message translates to:
  /// **'Privacy & permissions'**
  String get gsSecPrivacy;

  /// No description provided for @gsSecInvite.
  ///
  /// In en, this message translates to:
  /// **'Invite'**
  String get gsSecInvite;

  /// No description provided for @gsSecMembers.
  ///
  /// In en, this message translates to:
  /// **'Members ({count})'**
  String gsSecMembers(int count);

  /// No description provided for @gsSecActions.
  ///
  /// In en, this message translates to:
  /// **'Actions'**
  String get gsSecActions;

  /// No description provided for @gsFieldName.
  ///
  /// In en, this message translates to:
  /// **'Group name'**
  String get gsFieldName;

  /// No description provided for @gsFieldDesc.
  ///
  /// In en, this message translates to:
  /// **'Description'**
  String get gsFieldDesc;

  /// No description provided for @gsPrivate.
  ///
  /// In en, this message translates to:
  /// **'Private group'**
  String get gsPrivate;

  /// No description provided for @gsPrivateSub.
  ///
  /// In en, this message translates to:
  /// **'Only invited members can join'**
  String get gsPrivateSub;

  /// No description provided for @gsAnyonePost.
  ///
  /// In en, this message translates to:
  /// **'Anyone can post'**
  String get gsAnyonePost;

  /// No description provided for @gsAnyonePostSub.
  ///
  /// In en, this message translates to:
  /// **'If off, only admins can post'**
  String get gsAnyonePostSub;

  /// No description provided for @gsSearchMembers.
  ///
  /// In en, this message translates to:
  /// **'Search members…'**
  String get gsSearchMembers;

  /// No description provided for @pcPayoutHolderRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter the full name on the bank account'**
  String get pcPayoutHolderRequired;

  /// No description provided for @recTypeService.
  ///
  /// In en, this message translates to:
  /// **'Service'**
  String get recTypeService;

  /// No description provided for @recTypeCommunity.
  ///
  /// In en, this message translates to:
  /// **'Community'**
  String get recTypeCommunity;

  /// No description provided for @recTypeEvent.
  ///
  /// In en, this message translates to:
  /// **'Event'**
  String get recTypeEvent;

  /// No description provided for @trackDirectPayInfoProvider.
  ///
  /// In en, this message translates to:
  /// **'The customer pays you directly — agree the details in chat.'**
  String get trackDirectPayInfoProvider;

  /// No description provided for @trackDoneAfterStart.
  ///
  /// In en, this message translates to:
  /// **'You can confirm it here once the booking time starts.'**
  String get trackDoneAfterStart;

  /// No description provided for @reviewAlreadyDone.
  ///
  /// In en, this message translates to:
  /// **'You\'ve already reviewed this booking — thank you!'**
  String get reviewAlreadyDone;

  /// No description provided for @eventGetTickets.
  ///
  /// In en, this message translates to:
  /// **'Get tickets'**
  String get eventGetTickets;

  /// No description provided for @eventFree.
  ///
  /// In en, this message translates to:
  /// **'Free'**
  String get eventFree;

  /// No description provided for @eventFreeEntry.
  ///
  /// In en, this message translates to:
  /// **'Free entry'**
  String get eventFreeEntry;

  /// No description provided for @eventBuyTicket.
  ///
  /// In en, this message translates to:
  /// **'Buy ticket'**
  String get eventBuyTicket;

  /// No description provided for @eventProcessing.
  ///
  /// In en, this message translates to:
  /// **'Processing…'**
  String get eventProcessing;

  /// No description provided for @plansWelcomeTitle.
  ///
  /// In en, this message translates to:
  /// **'Welcome to {plan}!'**
  String plansWelcomeTitle(String plan);

  /// No description provided for @plansWelcomeBody.
  ///
  /// In en, this message translates to:
  /// **'Your new plan is active. Enjoy everything it unlocks.'**
  String get plansWelcomeBody;

  /// No description provided for @plansRestore.
  ///
  /// In en, this message translates to:
  /// **'Restore purchases'**
  String get plansRestore;

  /// No description provided for @plansRestoreNone.
  ///
  /// In en, this message translates to:
  /// **'No purchases to restore on this account.'**
  String get plansRestoreNone;

  /// No description provided for @plansStoreNote.
  ///
  /// In en, this message translates to:
  /// **'Billed by {store}. Renews automatically; cancel anytime in your {store} subscriptions.'**
  String plansStoreNote(String store);

  /// No description provided for @pcPdfFile.
  ///
  /// In en, this message translates to:
  /// **'PDF file'**
  String get pcPdfFile;

  /// No description provided for @pcFileTooBig.
  ///
  /// In en, this message translates to:
  /// **'That file is over 10 MB. Try a smaller one or a photo.'**
  String get pcFileTooBig;

  /// No description provided for @cardPayTitle.
  ///
  /// In en, this message translates to:
  /// **'Pay by card'**
  String get cardPayTitle;

  /// No description provided for @cardPayBody.
  ///
  /// In en, this message translates to:
  /// **'The booking fee is held on your card now and only taken when the service is done. It\'s released if you cancel 24 hours or more before, or if the provider cancels.'**
  String get cardPayBody;

  /// No description provided for @cardPayButton.
  ///
  /// In en, this message translates to:
  /// **'Continue to payment'**
  String get cardPayButton;

  /// No description provided for @cardPayWaitingTitle.
  ///
  /// In en, this message translates to:
  /// **'Finish your payment'**
  String get cardPayWaitingTitle;

  /// No description provided for @cardPayWaitingBody.
  ///
  /// In en, this message translates to:
  /// **'Complete the payment on the secure Flitt page. This screen updates by itself.'**
  String get cardPayWaitingBody;

  /// No description provided for @cardPayReopen.
  ///
  /// In en, this message translates to:
  /// **'Open payment page'**
  String get cardPayReopen;

  /// No description provided for @cardPayCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cardPayCancel;

  /// No description provided for @cardPayDeclined.
  ///
  /// In en, this message translates to:
  /// **'Your card was declined. No money was taken.'**
  String get cardPayDeclined;

  /// No description provided for @cardPayExpired.
  ///
  /// In en, this message translates to:
  /// **'The payment was not completed. No money was taken.'**
  String get cardPayExpired;

  /// No description provided for @cardPayChecking.
  ///
  /// In en, this message translates to:
  /// **'Checking your payment…'**
  String get cardPayChecking;

  /// No description provided for @cardPayLeft.
  ///
  /// In en, this message translates to:
  /// **'Payment not finished. You weren\'t charged, and your booking is still in your cart.'**
  String get cardPayLeft;

  /// No description provided for @cardPayUnknown.
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t check your payment. Please look in My Bookings before paying again.'**
  String get cardPayUnknown;

  /// No description provided for @cardPaySecure.
  ///
  /// In en, this message translates to:
  /// **'Secure payment by Flitt (TBC)'**
  String get cardPaySecure;

  /// No description provided for @exploreCityTbilisi.
  ///
  /// In en, this message translates to:
  /// **'Tbilisi'**
  String get exploreCityTbilisi;

  /// No description provided for @checksProgress.
  ///
  /// In en, this message translates to:
  /// **'{done} of {total} steps done'**
  String checksProgress(Object done, Object total);

  /// No description provided for @checksAllDone.
  ///
  /// In en, this message translates to:
  /// **'You\'re fully verified'**
  String get checksAllDone;

  /// No description provided for @checksNextStep.
  ///
  /// In en, this message translates to:
  /// **'Next: {step}'**
  String checksNextStep(Object step);

  /// No description provided for @checksContinue.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get checksContinue;

  /// No description provided for @checksNextBadge.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get checksNextBadge;

  /// No description provided for @plansOutcomeHelper.
  ///
  /// In en, this message translates to:
  /// **'Get booked more, worry less'**
  String get plansOutcomeHelper;

  /// No description provided for @plansOutcomeHelperSub.
  ///
  /// In en, this message translates to:
  /// **'More listings, a featured spot and tools that turn visits into bookings.'**
  String get plansOutcomeHelperSub;

  /// No description provided for @plansOutcomeNewcomer.
  ///
  /// In en, this message translates to:
  /// **'Settle into Tbilisi faster'**
  String get plansOutcomeNewcomer;

  /// No description provided for @plansOutcomeNewcomerSub.
  ///
  /// In en, this message translates to:
  /// **'Gracy plans your first weeks, and you get unlimited groups and early event access.'**
  String get plansOutcomeNewcomerSub;

  /// No description provided for @plansFaqTitle.
  ///
  /// In en, this message translates to:
  /// **'Questions'**
  String get plansFaqTitle;

  /// No description provided for @plansFaqCancelQ.
  ///
  /// In en, this message translates to:
  /// **'Can I cancel anytime?'**
  String get plansFaqCancelQ;

  /// No description provided for @plansFaqCancelA.
  ///
  /// In en, this message translates to:
  /// **'Yes. Cancel in your App Store or Google Play subscriptions and you keep the plan until the end of the period you paid for.'**
  String get plansFaqCancelA;

  /// No description provided for @plansFaqDowngradeQ.
  ///
  /// In en, this message translates to:
  /// **'What happens to my listings if I go back to free?'**
  String get plansFaqDowngradeQ;

  /// No description provided for @plansFaqDowngradeA.
  ///
  /// In en, this message translates to:
  /// **'Nothing is deleted. Listings over the free limit are hidden and come back as soon as you upgrade again, or you choose which stay live.'**
  String get plansFaqDowngradeA;

  /// No description provided for @plansFaqFreeQ.
  ///
  /// In en, this message translates to:
  /// **'What stays free for everyone?'**
  String get plansFaqFreeQ;

  /// No description provided for @plansFaqFreeA.
  ///
  /// In en, this message translates to:
  /// **'Verification, reviews and fair price checks are free on every plan. Booking a Helper never needs a paid plan.'**
  String get plansFaqFreeA;

  /// No description provided for @popularServices.
  ///
  /// In en, this message translates to:
  /// **'Popular Services'**
  String get popularServices;

  /// No description provided for @homeProviderServices.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 service} other{{count} services}}'**
  String homeProviderServices(int count);

  /// No description provided for @searchRequestTitle.
  ///
  /// In en, this message translates to:
  /// **'Can\'t find \"{query}\"?'**
  String searchRequestTitle(Object query);

  /// No description provided for @searchRequestBody.
  ///
  /// In en, this message translates to:
  /// **'Tell us and we\'ll look for trusted Helpers who offer it in Tbilisi.'**
  String get searchRequestBody;

  /// No description provided for @searchRequestButton.
  ///
  /// In en, this message translates to:
  /// **'Request \"{query}\"'**
  String searchRequestButton(Object query);

  /// No description provided for @searchRequestHint.
  ///
  /// In en, this message translates to:
  /// **'Free, and it takes one tap.'**
  String get searchRequestHint;

  /// No description provided for @searchRequestDoneTitle.
  ///
  /// In en, this message translates to:
  /// **'Request sent!'**
  String get searchRequestDoneTitle;

  /// No description provided for @searchRequestDoneBody.
  ///
  /// In en, this message translates to:
  /// **'Thanks! We\'ll work on bringing \"{query}\" to LifeKit and let you know when it\'s here.'**
  String searchRequestDoneBody(Object query);

  /// No description provided for @plansVerifyFirstTitle.
  ///
  /// In en, this message translates to:
  /// **'Verify your account first'**
  String get plansVerifyFirstTitle;

  /// No description provided for @plansVerifyFirstHelper.
  ///
  /// In en, this message translates to:
  /// **'Helper plans are for verified Helpers. Verify your identity (about 2 minutes), then come back to choose your plan.'**
  String get plansVerifyFirstHelper;

  /// No description provided for @plansVerifyFirstNewcomer.
  ///
  /// In en, this message translates to:
  /// **'Finish your account checks (email and age) before buying a plan. It only takes a moment.'**
  String get plansVerifyFirstNewcomer;

  /// No description provided for @plansVerifyFirstCta.
  ///
  /// In en, this message translates to:
  /// **'Go to verification'**
  String get plansVerifyFirstCta;

  /// No description provided for @editAvailabilityTitle.
  ///
  /// In en, this message translates to:
  /// **'Weekly availability'**
  String get editAvailabilityTitle;

  /// No description provided for @editAvailabilityEmpty.
  ///
  /// In en, this message translates to:
  /// **'Customers can only book the times you\'re available. Switch on your days below and set the hours, then save.'**
  String get editAvailabilityEmpty;

  /// No description provided for @homeGreetMorning.
  ///
  /// In en, this message translates to:
  /// **'Good morning, {name}'**
  String homeGreetMorning(Object name);

  /// No description provided for @homeGreetAfternoon.
  ///
  /// In en, this message translates to:
  /// **'Good afternoon, {name}'**
  String homeGreetAfternoon(Object name);

  /// No description provided for @homeGreetEvening.
  ///
  /// In en, this message translates to:
  /// **'Good evening, {name}'**
  String homeGreetEvening(Object name);

  /// No description provided for @heroEvent.
  ///
  /// In en, this message translates to:
  /// **'Event'**
  String get heroEvent;

  /// No description provided for @heroService.
  ///
  /// In en, this message translates to:
  /// **'Service'**
  String get heroService;

  /// No description provided for @heroSeeEvent.
  ///
  /// In en, this message translates to:
  /// **'See event'**
  String get heroSeeEvent;

  /// No description provided for @heroBook.
  ///
  /// In en, this message translates to:
  /// **'Book'**
  String get heroBook;

  /// No description provided for @heroFrom.
  ///
  /// In en, this message translates to:
  /// **'from {price}'**
  String heroFrom(Object price);

  /// No description provided for @storyViewProfile.
  ///
  /// In en, this message translates to:
  /// **'View profile'**
  String get storyViewProfile;

  /// No description provided for @storyViewEvent.
  ///
  /// In en, this message translates to:
  /// **'View event'**
  String get storyViewEvent;

  /// No description provided for @actBooking.
  ///
  /// In en, this message translates to:
  /// **'Someone booked {category} in {area}'**
  String actBooking(Object category, Object area);

  /// No description provided for @actBookingNoArea.
  ///
  /// In en, this message translates to:
  /// **'Someone just booked {category}'**
  String actBookingNoArea(Object category);

  /// No description provided for @actBookingAny.
  ///
  /// In en, this message translates to:
  /// **'Someone just booked a Helper'**
  String get actBookingAny;

  /// No description provided for @actHelper.
  ///
  /// In en, this message translates to:
  /// **'A new Helper joined LifeKit'**
  String get actHelper;

  /// No description provided for @actEvent.
  ///
  /// In en, this message translates to:
  /// **'New event: {title}'**
  String actEvent(Object title);

  /// No description provided for @actEventAny.
  ///
  /// In en, this message translates to:
  /// **'A new event was added'**
  String get actEventAny;

  /// No description provided for @actPost.
  ///
  /// In en, this message translates to:
  /// **'New post in the community'**
  String get actPost;

  /// No description provided for @nextBookingTitle.
  ///
  /// In en, this message translates to:
  /// **'Your next booking'**
  String get nextBookingTitle;

  /// No description provided for @nextBookingNow.
  ///
  /// In en, this message translates to:
  /// **'Now'**
  String get nextBookingNow;

  /// No description provided for @nextBookingIn.
  ///
  /// In en, this message translates to:
  /// **'in {time}'**
  String nextBookingIn(Object time);

  /// No description provided for @nextBookingToday.
  ///
  /// In en, this message translates to:
  /// **'Today, {time}'**
  String nextBookingToday(Object time);

  /// No description provided for @nextBookingTomorrow.
  ///
  /// In en, this message translates to:
  /// **'Tomorrow, {time}'**
  String nextBookingTomorrow(Object time);

  /// No description provided for @durHoursMinutes.
  ///
  /// In en, this message translates to:
  /// **'{hours} h {minutes} min'**
  String durHoursMinutes(int hours, int minutes);

  /// No description provided for @durMinutes.
  ///
  /// In en, this message translates to:
  /// **'{minutes} min'**
  String durMinutes(int minutes);

  /// No description provided for @proSwitchStepBank.
  ///
  /// In en, this message translates to:
  /// **'Add your Georgian bank account (IBAN) in your own name'**
  String get proSwitchStepBank;

  /// No description provided for @proBankTitle.
  ///
  /// In en, this message translates to:
  /// **'Last step: how we pay you'**
  String get proBankTitle;

  /// No description provided for @proBankBody.
  ///
  /// In en, this message translates to:
  /// **'Add a Georgian bank account (IBAN) in your own name and a screenshot or statement that shows it. The name must match your ID. You can be booked once we\'ve approved it.'**
  String get proBankBody;

  /// No description provided for @proBankCta.
  ///
  /// In en, this message translates to:
  /// **'Add bank account'**
  String get proBankCta;

  /// No description provided for @proBankLater.
  ///
  /// In en, this message translates to:
  /// **'Later'**
  String get proBankLater;

  /// No description provided for @placesCatAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get placesCatAll;

  /// No description provided for @placesCatFood.
  ///
  /// In en, this message translates to:
  /// **'Food'**
  String get placesCatFood;

  /// No description provided for @placesCatCafe.
  ///
  /// In en, this message translates to:
  /// **'Cafés'**
  String get placesCatCafe;

  /// No description provided for @placesCatSights.
  ///
  /// In en, this message translates to:
  /// **'Sights'**
  String get placesCatSights;

  /// No description provided for @placesCatNightlife.
  ///
  /// In en, this message translates to:
  /// **'Nightlife'**
  String get placesCatNightlife;

  /// No description provided for @placesCatWellness.
  ///
  /// In en, this message translates to:
  /// **'Wellness'**
  String get placesCatWellness;

  /// No description provided for @placesCatShopping.
  ///
  /// In en, this message translates to:
  /// **'Shopping'**
  String get placesCatShopping;

  /// No description provided for @placesCatStays.
  ///
  /// In en, this message translates to:
  /// **'Stays'**
  String get placesCatStays;

  /// No description provided for @placesCatEssentials.
  ///
  /// In en, this message translates to:
  /// **'Essentials'**
  String get placesCatEssentials;

  /// No description provided for @placesColTopRated.
  ///
  /// In en, this message translates to:
  /// **'Top rated near you'**
  String get placesColTopRated;

  /// No description provided for @placesColOpenNow.
  ///
  /// In en, this message translates to:
  /// **'Open right now'**
  String get placesColOpenNow;

  /// No description provided for @placesColHiddenGems.
  ///
  /// In en, this message translates to:
  /// **'Hidden gems'**
  String get placesColHiddenGems;

  /// No description provided for @placesColCafe.
  ///
  /// In en, this message translates to:
  /// **'Coffee & brunch'**
  String get placesColCafe;

  /// No description provided for @placesColFood.
  ///
  /// In en, this message translates to:
  /// **'Where to eat'**
  String get placesColFood;

  /// No description provided for @placesColSights.
  ///
  /// In en, this message translates to:
  /// **'Must-see sights'**
  String get placesColSights;

  /// No description provided for @placesColNightlife.
  ///
  /// In en, this message translates to:
  /// **'Nights out'**
  String get placesColNightlife;

  /// No description provided for @placesColWellness.
  ///
  /// In en, this message translates to:
  /// **'Relax & recharge'**
  String get placesColWellness;

  /// No description provided for @placesAllNearby.
  ///
  /// In en, this message translates to:
  /// **'All places nearby'**
  String get placesAllNearby;

  /// No description provided for @placesOpenNow.
  ///
  /// In en, this message translates to:
  /// **'Open now'**
  String get placesOpenNow;

  /// No description provided for @placesClosedNow.
  ///
  /// In en, this message translates to:
  /// **'Closed now'**
  String get placesClosedNow;

  /// No description provided for @placesReviewsCount.
  ///
  /// In en, this message translates to:
  /// **'{count} reviews'**
  String placesReviewsCount(Object count);

  /// No description provided for @placesReviews.
  ///
  /// In en, this message translates to:
  /// **'What people say'**
  String get placesReviews;

  /// No description provided for @placesAmenities.
  ///
  /// In en, this message translates to:
  /// **'Good to know'**
  String get placesAmenities;

  /// No description provided for @placesOpenInMaps.
  ///
  /// In en, this message translates to:
  /// **'Open in Google Maps'**
  String get placesOpenInMaps;

  /// No description provided for @placesGoogleCredit.
  ///
  /// In en, this message translates to:
  /// **'Ratings, reviews and photos from Google'**
  String get placesGoogleCredit;

  /// No description provided for @placesPhotoBy.
  ///
  /// In en, this message translates to:
  /// **'Photos: {names}'**
  String placesPhotoBy(Object names);

  /// No description provided for @placesDiscoverTitle.
  ///
  /// In en, this message translates to:
  /// **'Discover Tbilisi'**
  String get placesDiscoverTitle;

  /// No description provided for @placesDiscoverSub.
  ///
  /// In en, this message translates to:
  /// **'Top-rated spots near you, with real reviews'**
  String get placesDiscoverSub;

  /// No description provided for @placesSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search cafés, restaurants, sights…'**
  String get placesSearchHint;

  /// No description provided for @placesNearYou.
  ///
  /// In en, this message translates to:
  /// **'Near you'**
  String get placesNearYou;

  /// No description provided for @placesToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get placesToday;

  /// No description provided for @placesAmDineIn.
  ///
  /// In en, this message translates to:
  /// **'Dine-in'**
  String get placesAmDineIn;

  /// No description provided for @placesAmTakeout.
  ///
  /// In en, this message translates to:
  /// **'Takeaway'**
  String get placesAmTakeout;

  /// No description provided for @placesAmDelivery.
  ///
  /// In en, this message translates to:
  /// **'Delivery'**
  String get placesAmDelivery;

  /// No description provided for @placesAmOutdoor.
  ///
  /// In en, this message translates to:
  /// **'Outdoor seating'**
  String get placesAmOutdoor;

  /// No description provided for @placesAmReservations.
  ///
  /// In en, this message translates to:
  /// **'Takes reservations'**
  String get placesAmReservations;

  /// No description provided for @placesAmVegetarian.
  ///
  /// In en, this message translates to:
  /// **'Vegetarian options'**
  String get placesAmVegetarian;

  /// No description provided for @placesAmBreakfast.
  ///
  /// In en, this message translates to:
  /// **'Breakfast'**
  String get placesAmBreakfast;

  /// No description provided for @placesAmBrunch.
  ///
  /// In en, this message translates to:
  /// **'Brunch'**
  String get placesAmBrunch;

  /// No description provided for @placesAmCoffee.
  ///
  /// In en, this message translates to:
  /// **'Great coffee'**
  String get placesAmCoffee;

  /// No description provided for @placesAmWine.
  ///
  /// In en, this message translates to:
  /// **'Wine'**
  String get placesAmWine;

  /// No description provided for @placesAmKids.
  ///
  /// In en, this message translates to:
  /// **'Good for kids'**
  String get placesAmKids;

  /// No description provided for @placesAmGroups.
  ///
  /// In en, this message translates to:
  /// **'Good for groups'**
  String get placesAmGroups;

  /// No description provided for @placesAmDogs.
  ///
  /// In en, this message translates to:
  /// **'Dogs allowed'**
  String get placesAmDogs;

  /// No description provided for @placesAmLiveMusic.
  ///
  /// In en, this message translates to:
  /// **'Live music'**
  String get placesAmLiveMusic;

  /// No description provided for @placesAmWheelchair.
  ///
  /// In en, this message translates to:
  /// **'Wheelchair accessible'**
  String get placesAmWheelchair;

  /// No description provided for @placesAmCards.
  ///
  /// In en, this message translates to:
  /// **'Cards accepted'**
  String get placesAmCards;

  /// No description provided for @placesAmParking.
  ///
  /// In en, this message translates to:
  /// **'Parking'**
  String get placesAmParking;

  /// No description provided for @placesDiscoverCity.
  ///
  /// In en, this message translates to:
  /// **'Discover {city}'**
  String placesDiscoverCity(Object city);

  /// No description provided for @placesFeatured.
  ///
  /// In en, this message translates to:
  /// **'Loved by locals'**
  String get placesFeatured;

  /// No description provided for @trackProviderCancelTitle.
  ///
  /// In en, this message translates to:
  /// **'Cancel this booking?'**
  String get trackProviderCancelTitle;

  /// No description provided for @trackProviderCancelBody.
  ///
  /// In en, this message translates to:
  /// **'The client will be told right away. They may have planned their day around it, so please only cancel if you really can\'t make it.'**
  String get trackProviderCancelBody;

  /// No description provided for @trackProviderCancelled.
  ///
  /// In en, this message translates to:
  /// **'Booking cancelled. The client has been told.'**
  String get trackProviderCancelled;

  /// No description provided for @swapNotFound.
  ///
  /// In en, this message translates to:
  /// **'This swap isn\'t available anymore.'**
  String get swapNotFound;

  /// No description provided for @swapAcceptTitle.
  ///
  /// In en, this message translates to:
  /// **'Agree to this swap?'**
  String get swapAcceptTitle;

  /// No description provided for @swapAcceptBody.
  ///
  /// In en, this message translates to:
  /// **'You and {name} will each get a session at the times shown. You can still cancel later if something comes up.'**
  String swapAcceptBody(Object name);

  /// No description provided for @swapAcceptCta.
  ///
  /// In en, this message translates to:
  /// **'Accept swap'**
  String get swapAcceptCta;

  /// No description provided for @swapAcceptedSub.
  ///
  /// In en, this message translates to:
  /// **'Both sessions are booked. Find them here in Skill Swap.'**
  String get swapAcceptedSub;

  /// No description provided for @swapPickYourService.
  ///
  /// In en, this message translates to:
  /// **'Which of your services will you give?'**
  String get swapPickYourService;

  /// No description provided for @swapAskedToast.
  ///
  /// In en, this message translates to:
  /// **'Asked {name} for something else'**
  String swapAskedToast(Object name);

  /// No description provided for @swapCounterSentToast.
  ///
  /// In en, this message translates to:
  /// **'Counter offer sent to {name}'**
  String swapCounterSentToast(Object name);

  /// No description provided for @swapDeclineTitle.
  ///
  /// In en, this message translates to:
  /// **'Decline this swap?'**
  String get swapDeclineTitle;

  /// No description provided for @swapReasonNotInterested.
  ///
  /// In en, this message translates to:
  /// **'Not what I need'**
  String get swapReasonNotInterested;

  /// No description provided for @swapReasonBadTime.
  ///
  /// In en, this message translates to:
  /// **'Time doesn\'t work'**
  String get swapReasonBadTime;

  /// No description provided for @swapReasonTooFar.
  ///
  /// In en, this message translates to:
  /// **'Too far away'**
  String get swapReasonTooFar;

  /// No description provided for @swapReasonOther.
  ///
  /// In en, this message translates to:
  /// **'Something else'**
  String get swapReasonOther;

  /// No description provided for @swapCancelAcceptedTitle.
  ///
  /// In en, this message translates to:
  /// **'Cancel this swap?'**
  String get swapCancelAcceptedTitle;

  /// No description provided for @swapCancelOfferTitle.
  ///
  /// In en, this message translates to:
  /// **'Withdraw this offer?'**
  String get swapCancelOfferTitle;

  /// No description provided for @swapCancelAcceptedBody.
  ///
  /// In en, this message translates to:
  /// **'Both sessions will be cancelled and {name} will be told right away.'**
  String swapCancelAcceptedBody(Object name);

  /// No description provided for @swapReasonCantMakeIt.
  ///
  /// In en, this message translates to:
  /// **'I can\'t make it'**
  String get swapReasonCantMakeIt;

  /// No description provided for @swapReasonChangedMind.
  ///
  /// In en, this message translates to:
  /// **'Changed my mind'**
  String get swapReasonChangedMind;

  /// No description provided for @swapReasonFoundOther.
  ///
  /// In en, this message translates to:
  /// **'Found another swap'**
  String get swapReasonFoundOther;

  /// No description provided for @swapCancelCta.
  ///
  /// In en, this message translates to:
  /// **'Yes, cancel'**
  String get swapCancelCta;

  /// No description provided for @swapReasonOptional.
  ///
  /// In en, this message translates to:
  /// **'Tell them why (optional)'**
  String get swapReasonOptional;

  /// No description provided for @swapReasonOtherHint.
  ///
  /// In en, this message translates to:
  /// **'Write a short reason'**
  String get swapReasonOtherHint;

  /// No description provided for @swapKeepIt.
  ///
  /// In en, this message translates to:
  /// **'Keep it'**
  String get swapKeepIt;

  /// No description provided for @swapDetailTitle.
  ///
  /// In en, this message translates to:
  /// **'Skill swap'**
  String get swapDetailTitle;

  /// No description provided for @swapFairnessTip.
  ///
  /// In en, this message translates to:
  /// **'Heads up: you give {mine} and get {theirs}. If that feels uneven, suggest a different length.'**
  String swapFairnessTip(Object mine, Object theirs);

  /// No description provided for @swapSafetyTip.
  ///
  /// In en, this message translates to:
  /// **'First swap together? Meeting somewhere public, or online, is a good idea.'**
  String get swapSafetyTip;

  /// No description provided for @swapEditMyWants.
  ///
  /// In en, this message translates to:
  /// **'Edit what I\'m looking for'**
  String get swapEditMyWants;

  /// No description provided for @swapCancelSwap.
  ///
  /// In en, this message translates to:
  /// **'Cancel swap'**
  String get swapCancelSwap;

  /// No description provided for @swapCancelOffer.
  ///
  /// In en, this message translates to:
  /// **'Withdraw offer'**
  String get swapCancelOffer;

  /// No description provided for @swapStatusYourTurn.
  ///
  /// In en, this message translates to:
  /// **'Your turn — accept, counter or decline'**
  String get swapStatusYourTurn;

  /// No description provided for @swapStatusWaiting.
  ///
  /// In en, this message translates to:
  /// **'Waiting for {name} to answer'**
  String swapStatusWaiting(Object name);

  /// No description provided for @swapStatusOn.
  ///
  /// In en, this message translates to:
  /// **'Swap is on!'**
  String get swapStatusOn;

  /// No description provided for @swapStatusDone.
  ///
  /// In en, this message translates to:
  /// **'Swap completed'**
  String get swapStatusDone;

  /// No description provided for @swapStatusExpired.
  ///
  /// In en, this message translates to:
  /// **'This offer expired'**
  String get swapStatusExpired;

  /// No description provided for @swapYou.
  ///
  /// In en, this message translates to:
  /// **'You'**
  String get swapYou;

  /// No description provided for @swapRound.
  ///
  /// In en, this message translates to:
  /// **'Round {n}'**
  String swapRound(Object n);

  /// No description provided for @swapExpiresIn.
  ///
  /// In en, this message translates to:
  /// **'Expires in {time}'**
  String swapExpiresIn(Object time);

  /// No description provided for @swapDays.
  ///
  /// In en, this message translates to:
  /// **'{n} days'**
  String swapDays(Object n);

  /// No description provided for @swapHours.
  ///
  /// In en, this message translates to:
  /// **'{n} h'**
  String swapHours(Object n);

  /// No description provided for @swapMinutes.
  ///
  /// In en, this message translates to:
  /// **'{n} min'**
  String swapMinutes(Object n);

  /// No description provided for @swapHoursMinutes.
  ///
  /// In en, this message translates to:
  /// **'{h} h {m} min'**
  String swapHoursMinutes(Object h, Object m);

  /// No description provided for @swapAtYourPlace.
  ///
  /// In en, this message translates to:
  /// **'At your place'**
  String get swapAtYourPlace;

  /// No description provided for @swapAtTheirPlace.
  ///
  /// In en, this message translates to:
  /// **'At {name}\'s place'**
  String swapAtTheirPlace(Object name);

  /// No description provided for @swapPlaceOnline.
  ///
  /// In en, this message translates to:
  /// **'Online'**
  String get swapPlaceOnline;

  /// No description provided for @swapPlaceMeet.
  ///
  /// In en, this message translates to:
  /// **'Meet up'**
  String get swapPlaceMeet;

  /// No description provided for @swapPlaceTbd.
  ///
  /// In en, this message translates to:
  /// **'Place to agree'**
  String get swapPlaceTbd;

  /// No description provided for @swapYouGive.
  ///
  /// In en, this message translates to:
  /// **'You give'**
  String get swapYouGive;

  /// No description provided for @swapYouGet.
  ///
  /// In en, this message translates to:
  /// **'{name} gives you'**
  String swapYouGet(Object name);

  /// No description provided for @swapAnyIn.
  ///
  /// In en, this message translates to:
  /// **'Anything in {category}'**
  String swapAnyIn(Object category);

  /// No description provided for @swapNotChosen.
  ///
  /// In en, this message translates to:
  /// **'Not chosen yet'**
  String get swapNotChosen;

  /// No description provided for @swapUsuallyCosts.
  ///
  /// In en, this message translates to:
  /// **'Usually {price} ₾ — free in this swap'**
  String swapUsuallyCosts(Object price);

  /// No description provided for @swapTimeTbd.
  ///
  /// In en, this message translates to:
  /// **'Time to agree'**
  String get swapTimeTbd;

  /// No description provided for @swapLengthTbd.
  ///
  /// In en, this message translates to:
  /// **'Length to agree'**
  String get swapLengthTbd;

  /// No description provided for @swapChat.
  ///
  /// In en, this message translates to:
  /// **'Chat'**
  String get swapChat;

  /// No description provided for @swapOpenSession.
  ///
  /// In en, this message translates to:
  /// **'Open session'**
  String get swapOpenSession;

  /// No description provided for @swapChangedBadge.
  ///
  /// In en, this message translates to:
  /// **'CHANGED'**
  String get swapChangedBadge;

  /// No description provided for @swapSessionDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get swapSessionDone;

  /// No description provided for @swapSessionCancelled.
  ///
  /// In en, this message translates to:
  /// **'Cancelled'**
  String get swapSessionCancelled;

  /// No description provided for @swapSessionDisputed.
  ///
  /// In en, this message translates to:
  /// **'Problem reported'**
  String get swapSessionDisputed;

  /// No description provided for @swapSessionUpcoming.
  ///
  /// In en, this message translates to:
  /// **'Upcoming'**
  String get swapSessionUpcoming;

  /// No description provided for @swapViewProfile.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get swapViewProfile;

  /// No description provided for @swapReviewsN.
  ///
  /// In en, this message translates to:
  /// **'{n} reviews'**
  String swapReviewsN(Object n);

  /// No description provided for @swapSwapsDone.
  ///
  /// In en, this message translates to:
  /// **'swaps done'**
  String get swapSwapsDone;

  /// No description provided for @swapMemberSince.
  ///
  /// In en, this message translates to:
  /// **'member since'**
  String get swapMemberSince;

  /// No description provided for @swapLookingFor.
  ///
  /// In en, this message translates to:
  /// **'{name} is looking for'**
  String swapLookingFor(Object name);

  /// No description provided for @swapNoWantsYet.
  ///
  /// In en, this message translates to:
  /// **'{name} hasn\'t added anything yet.'**
  String swapNoWantsYet(Object name);

  /// No description provided for @swapYouHaveWhatTheyWant.
  ///
  /// In en, this message translates to:
  /// **'✨ You offer something they\'re looking for!'**
  String get swapYouHaveWhatTheyWant;

  /// No description provided for @swapTimeline.
  ///
  /// In en, this message translates to:
  /// **'How it\'s going'**
  String get swapTimeline;

  /// No description provided for @swapEvProposed.
  ///
  /// In en, this message translates to:
  /// **'{name} sent the offer'**
  String swapEvProposed(Object name);

  /// No description provided for @swapEvCountered.
  ///
  /// In en, this message translates to:
  /// **'{name} sent a counter offer'**
  String swapEvCountered(Object name);

  /// No description provided for @swapEvAskedInstead.
  ///
  /// In en, this message translates to:
  /// **'{name} asked for something else'**
  String swapEvAskedInstead(Object name);

  /// No description provided for @swapEvAccepted.
  ///
  /// In en, this message translates to:
  /// **'{name} accepted 🎉'**
  String swapEvAccepted(Object name);

  /// No description provided for @swapEvDeclined.
  ///
  /// In en, this message translates to:
  /// **'{name} declined'**
  String swapEvDeclined(Object name);

  /// No description provided for @swapEvCancelled.
  ///
  /// In en, this message translates to:
  /// **'{name} cancelled'**
  String swapEvCancelled(Object name);

  /// No description provided for @swapHalfYours.
  ///
  /// In en, this message translates to:
  /// **'your session'**
  String get swapHalfYours;

  /// No description provided for @swapHalfTheirs.
  ///
  /// In en, this message translates to:
  /// **'{name}\'s session'**
  String swapHalfTheirs(Object name);

  /// No description provided for @swapChgYourService.
  ///
  /// In en, this message translates to:
  /// **'You give: {service}'**
  String swapChgYourService(Object service);

  /// No description provided for @swapChgTheirService.
  ///
  /// In en, this message translates to:
  /// **'{name} gives: {service}'**
  String swapChgTheirService(Object name, Object service);

  /// No description provided for @swapChgTime.
  ///
  /// In en, this message translates to:
  /// **'New time for {half}: {time}'**
  String swapChgTime(Object half, Object time);

  /// No description provided for @swapChgLength.
  ///
  /// In en, this message translates to:
  /// **'New length for {half}: {length}'**
  String swapChgLength(Object half, Object length);

  /// No description provided for @swapChgPlace.
  ///
  /// In en, this message translates to:
  /// **'New place for {half}'**
  String swapChgPlace(Object half);

  /// No description provided for @swapAskQuestion.
  ///
  /// In en, this message translates to:
  /// **'Ask {name} something…'**
  String swapAskQuestion(Object name);

  /// No description provided for @swapAskInstead.
  ///
  /// In en, this message translates to:
  /// **'Ask for something else'**
  String get swapAskInstead;

  /// No description provided for @swapCounter.
  ///
  /// In en, this message translates to:
  /// **'Counter offer'**
  String get swapCounter;

  /// No description provided for @swapWaitingHint.
  ///
  /// In en, this message translates to:
  /// **'Your offer is with {name}. You\'ll get a notification when they answer — they can accept, counter or ask for something else.'**
  String swapWaitingHint(Object name);

  /// No description provided for @swapOnHint.
  ///
  /// In en, this message translates to:
  /// **'Each session has its own chat. After each one, both of you mark it done. If someone doesn\'t show up, open the session and report a problem.'**
  String get swapOnHint;

  /// No description provided for @swapCounterNothing.
  ///
  /// In en, this message translates to:
  /// **'Change something or add a message first.'**
  String get swapCounterNothing;

  /// No description provided for @swapAskInsteadHint.
  ///
  /// In en, this message translates to:
  /// **'Pick another service {name} offers.'**
  String swapAskInsteadHint(Object name);

  /// No description provided for @swapCounterTitle.
  ///
  /// In en, this message translates to:
  /// **'Counter offer'**
  String get swapCounterTitle;

  /// No description provided for @swapCounterSub.
  ///
  /// In en, this message translates to:
  /// **'Change anything — {name} answers next'**
  String swapCounterSub(Object name);

  /// No description provided for @swapCounterNote.
  ///
  /// In en, this message translates to:
  /// **'Message (optional)'**
  String get swapCounterNote;

  /// No description provided for @swapCounterNoteHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Could we do Saturday instead, {name}?'**
  String swapCounterNoteHint(Object name);

  /// No description provided for @swapAskInsteadSend.
  ///
  /// In en, this message translates to:
  /// **'Send request'**
  String get swapAskInsteadSend;

  /// No description provided for @swapCounterSend.
  ///
  /// In en, this message translates to:
  /// **'Send counter offer'**
  String get swapCounterSend;

  /// No description provided for @swapNoServices.
  ///
  /// In en, this message translates to:
  /// **'No active services.'**
  String get swapNoServices;

  /// No description provided for @swapPlaceMine.
  ///
  /// In en, this message translates to:
  /// **'My place'**
  String get swapPlaceMine;

  /// No description provided for @swapPlaceTheirs.
  ///
  /// In en, this message translates to:
  /// **'{name}\'s place'**
  String swapPlaceTheirs(Object name);

  /// No description provided for @swapPickTime.
  ///
  /// In en, this message translates to:
  /// **'Pick a day and time'**
  String get swapPickTime;

  /// No description provided for @swapChange.
  ///
  /// In en, this message translates to:
  /// **'Change'**
  String get swapChange;

  /// No description provided for @swapLength.
  ///
  /// In en, this message translates to:
  /// **'How long'**
  String get swapLength;

  /// No description provided for @swapWhere.
  ///
  /// In en, this message translates to:
  /// **'Where'**
  String get swapWhere;

  /// No description provided for @swapPlaceOnlineHint.
  ///
  /// In en, this message translates to:
  /// **'Link or app (optional)'**
  String get swapPlaceOnlineHint;

  /// No description provided for @swapPlaceHint.
  ///
  /// In en, this message translates to:
  /// **'Address or meeting spot (optional)'**
  String get swapPlaceHint;

  /// No description provided for @swapWantsEmpty.
  ///
  /// In en, this message translates to:
  /// **'Add skills you\'d like to get. People who offer them will see you\'re a match.'**
  String get swapWantsEmpty;

  /// No description provided for @swapWantsAddFirst.
  ///
  /// In en, this message translates to:
  /// **'Add what you\'re looking for'**
  String get swapWantsAddFirst;

  /// No description provided for @swapWantsAdd.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get swapWantsAdd;

  /// No description provided for @swapWantsHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Guitar lessons, English, Haircut'**
  String get swapWantsHint;

  /// No description provided for @swapWantsDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get swapWantsDone;

  /// No description provided for @swapWantsIdeas.
  ///
  /// In en, this message translates to:
  /// **'Ideas'**
  String get swapWantsIdeas;

  /// No description provided for @swapWantsTitle.
  ///
  /// In en, this message translates to:
  /// **'I\'m looking for'**
  String get swapWantsTitle;

  /// No description provided for @swapWantsSub.
  ///
  /// In en, this message translates to:
  /// **'Change it any time — it updates your matches straight away'**
  String get swapWantsSub;

  /// No description provided for @swapCounterShort.
  ///
  /// In en, this message translates to:
  /// **'Counter'**
  String get swapCounterShort;

  /// No description provided for @swapTheyReplied.
  ///
  /// In en, this message translates to:
  /// **'{name} replied — review'**
  String swapTheyReplied(Object name);

  /// No description provided for @swapStatusExpiredPill.
  ///
  /// In en, this message translates to:
  /// **'Expired'**
  String get swapStatusExpiredPill;

  /// No description provided for @swapYourTurnPill.
  ///
  /// In en, this message translates to:
  /// **'Your turn'**
  String get swapYourTurnPill;

  /// No description provided for @swapOpen.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get swapOpen;

  /// No description provided for @swapPlaceGiver.
  ///
  /// In en, this message translates to:
  /// **'At the giver\'s place'**
  String get swapPlaceGiver;

  /// No description provided for @swapPlaceLater.
  ///
  /// In en, this message translates to:
  /// **'Decide later'**
  String get swapPlaceLater;

  /// No description provided for @swapCanChangeLater.
  ///
  /// In en, this message translates to:
  /// **'You can both change times, places and lengths before agreeing.'**
  String get swapCanChangeLater;

  /// No description provided for @swapMatchMutual.
  ///
  /// In en, this message translates to:
  /// **'You both match'**
  String get swapMatchMutual;

  /// No description provided for @swapMatchYourWants.
  ///
  /// In en, this message translates to:
  /// **'On your wants list'**
  String get swapMatchYourWants;

  /// No description provided for @swapMatchTheyWantYours.
  ///
  /// In en, this message translates to:
  /// **'Wants what you offer'**
  String get swapMatchTheyWantYours;

  /// No description provided for @swapWantsProfileTitle.
  ///
  /// In en, this message translates to:
  /// **'Skill Swap: I\'m looking for'**
  String get swapWantsProfileTitle;

  /// No description provided for @trackSwapCancelHint.
  ///
  /// In en, this message translates to:
  /// **'This is part of a skill swap. To cancel, open the swap — both sessions are cancelled together.'**
  String get trackSwapCancelHint;

  /// No description provided for @swapOpenSwap.
  ///
  /// In en, this message translates to:
  /// **'Open the swap'**
  String get swapOpenSwap;

  /// No description provided for @lsServicesTitle.
  ///
  /// In en, this message translates to:
  /// **'Services & prices'**
  String get lsServicesTitle;

  /// No description provided for @lsServicesHint.
  ///
  /// In en, this message translates to:
  /// **'Add each service you offer with its own price. Customers choose from this list.'**
  String get lsServicesHint;

  /// No description provided for @lsSuggestedTitle.
  ///
  /// In en, this message translates to:
  /// **'Suggestions for this category'**
  String get lsSuggestedTitle;

  /// No description provided for @lsAddCustomService.
  ///
  /// In en, this message translates to:
  /// **'Add custom service'**
  String get lsAddCustomService;

  /// No description provided for @lsServiceNameHint.
  ///
  /// In en, this message translates to:
  /// **'Service name, e.g. Box braids, size 5'**
  String get lsServiceNameHint;

  /// No description provided for @lsPriceHint.
  ///
  /// In en, this message translates to:
  /// **'Price'**
  String get lsPriceHint;

  /// No description provided for @lsNoteHint.
  ///
  /// In en, this message translates to:
  /// **'Optional note: what\'s included, size, conditions'**
  String get lsNoteHint;

  /// No description provided for @lsUnitService.
  ///
  /// In en, this message translates to:
  /// **'per service'**
  String get lsUnitService;

  /// No description provided for @lsUnitHour.
  ///
  /// In en, this message translates to:
  /// **'per hour'**
  String get lsUnitHour;

  /// No description provided for @lsUnitSession.
  ///
  /// In en, this message translates to:
  /// **'per session'**
  String get lsUnitSession;

  /// No description provided for @lsEmptyServices.
  ///
  /// In en, this message translates to:
  /// **'No services yet. Tap a suggestion or add your own.'**
  String get lsEmptyServices;

  /// No description provided for @lsNeedOneService.
  ///
  /// In en, this message translates to:
  /// **'Add at least one service with a price before publishing.'**
  String get lsNeedOneService;

  /// No description provided for @lsServiceNeedsName.
  ///
  /// In en, this message translates to:
  /// **'Every service needs a name.'**
  String get lsServiceNeedsName;

  /// No description provided for @lsServiceNeedsPrice.
  ///
  /// In en, this message translates to:
  /// **'Add a price for \"{name}\".'**
  String lsServiceNeedsPrice(String name);

  /// No description provided for @lsTooManyServices.
  ///
  /// In en, this message translates to:
  /// **'A listing can have up to {count} services.'**
  String lsTooManyServices(int count);

  /// No description provided for @lsRemoveService.
  ///
  /// In en, this message translates to:
  /// **'Remove service'**
  String get lsRemoveService;

  /// No description provided for @bookAgain.
  ///
  /// In en, this message translates to:
  /// **'Book again'**
  String get bookAgain;

  /// No description provided for @enqAskQuestion.
  ///
  /// In en, this message translates to:
  /// **'Ask a question'**
  String get enqAskQuestion;

  /// No description provided for @enqBanner.
  ///
  /// In en, this message translates to:
  /// **'Ask anything before you book. Phone numbers, emails and links stay hidden until a booking is confirmed.'**
  String get enqBanner;

  /// No description provided for @enqContactHidden.
  ///
  /// In en, this message translates to:
  /// **'Contact details are hidden until a booking is confirmed. Keep the conversation on LifeKit so you\'re protected.'**
  String get enqContactHidden;

  /// No description provided for @enqLabel.
  ///
  /// In en, this message translates to:
  /// **'Question before booking'**
  String get enqLabel;

  /// No description provided for @enqEmpty.
  ///
  /// In en, this message translates to:
  /// **'Ask about availability, prices or what\'s included.'**
  String get enqEmpty;

  /// No description provided for @enqTypeHint.
  ///
  /// In en, this message translates to:
  /// **'Write your question…'**
  String get enqTypeHint;

  /// No description provided for @enqBook.
  ///
  /// In en, this message translates to:
  /// **'Book'**
  String get enqBook;

  /// No description provided for @enqSectionTitle.
  ///
  /// In en, this message translates to:
  /// **'Questions'**
  String get enqSectionTitle;

  /// No description provided for @enqAbout.
  ///
  /// In en, this message translates to:
  /// **'About: {service}'**
  String enqAbout(String service);

  /// No description provided for @swapTabMine.
  ///
  /// In en, this message translates to:
  /// **'My swaps'**
  String get swapTabMine;

  /// No description provided for @swapNoMine.
  ///
  /// In en, this message translates to:
  /// **'No swaps yet'**
  String get swapNoMine;

  /// No description provided for @swapMineHint.
  ///
  /// In en, this message translates to:
  /// **'Offers you send or get, and agreed swaps, all show up here.'**
  String get swapMineHint;

  /// No description provided for @swapStatusPartial.
  ///
  /// In en, this message translates to:
  /// **'Partly done'**
  String get swapStatusPartial;

  /// No description provided for @swapStatusPartialLong.
  ///
  /// In en, this message translates to:
  /// **'Only one session happened'**
  String get swapStatusPartialLong;

  /// No description provided for @swapPartialHint.
  ///
  /// In en, this message translates to:
  /// **'One session took place and the other was cancelled, so this swap is closed. If something went wrong, report the session.'**
  String get swapPartialHint;

  /// No description provided for @swapExpiredHint.
  ///
  /// In en, this message translates to:
  /// **'{name} didn\'t answer in time (or the proposed time passed), so this offer closed. You can propose a new one any time.'**
  String swapExpiredHint(String name);

  /// No description provided for @swapCancelLocked.
  ///
  /// In en, this message translates to:
  /// **'A session has already taken place, so this swap can\'t be cancelled. If the other session doesn\'t happen, report it on that session.'**
  String get swapCancelLocked;

  /// No description provided for @swapReportNoShow.
  ///
  /// In en, this message translates to:
  /// **'{name} didn\'t come'**
  String swapReportNoShow(String name);

  /// No description provided for @swapReportNotHappened.
  ///
  /// In en, this message translates to:
  /// **'Report a problem'**
  String get swapReportNotHappened;

  /// No description provided for @swapPriceGapTip.
  ///
  /// In en, this message translates to:
  /// **'Your listing is usually {mine}, theirs {theirs}. Adjust the session lengths so the swap feels fair to both.'**
  String swapPriceGapTip(String mine, String theirs);

  /// No description provided for @swapOpenToSwapTitle.
  ///
  /// In en, this message translates to:
  /// **'Open to a skill swap'**
  String get swapOpenToSwapTitle;

  /// No description provided for @swapOpenToSwapBody.
  ///
  /// In en, this message translates to:
  /// **'Trade one of your services for this one, no money needed.'**
  String get swapOpenToSwapBody;

  /// No description provided for @swapCompletedCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 swap completed} other{{count} swaps completed}} · no money needed'**
  String swapCompletedCount(int count);

  /// No description provided for @swapProposeCta.
  ///
  /// In en, this message translates to:
  /// **'Propose'**
  String get swapProposeCta;

  /// No description provided for @swapStatYourTurn.
  ///
  /// In en, this message translates to:
  /// **'Your turn'**
  String get swapStatYourTurn;

  /// No description provided for @swapStatWaiting.
  ///
  /// In en, this message translates to:
  /// **'Waiting'**
  String get swapStatWaiting;

  /// No description provided for @swapStatActive.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get swapStatActive;

  /// No description provided for @swapActiveTitle.
  ///
  /// In en, this message translates to:
  /// **'Active swaps'**
  String get swapActiveTitle;

  /// No description provided for @swapNextSession.
  ///
  /// In en, this message translates to:
  /// **'Next session: {time}'**
  String swapNextSession(String time);

  /// No description provided for @swapSessionsDone.
  ///
  /// In en, this message translates to:
  /// **'{done} of {total} sessions done'**
  String swapSessionsDone(int done, int total);

  /// No description provided for @disputeReasonNoShow.
  ///
  /// In en, this message translates to:
  /// **'Customer didn\'t come'**
  String get disputeReasonNoShow;

  /// No description provided for @trackReportNoShow.
  ///
  /// In en, this message translates to:
  /// **'Customer didn\'t show up'**
  String get trackReportNoShow;

  /// No description provided for @disputeNoShowIntro.
  ///
  /// In en, this message translates to:
  /// **'Tell us what happened. Our team checks both sides before deciding, and the customer can add theirs.'**
  String get disputeNoShowIntro;

  /// No description provided for @disputeNoShowHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. I waited 30 minutes at the address and called twice…'**
  String get disputeNoShowHint;

  /// No description provided for @disputeProviderReport.
  ///
  /// In en, this message translates to:
  /// **'Provider\'s report'**
  String get disputeProviderReport;

  /// No description provided for @disputeCustomerSide.
  ///
  /// In en, this message translates to:
  /// **'Customer\'s side'**
  String get disputeCustomerSide;

  /// No description provided for @sdReportListing.
  ///
  /// In en, this message translates to:
  /// **'Report this listing'**
  String get sdReportListing;

  /// No description provided for @sdShareFeed.
  ///
  /// In en, this message translates to:
  /// **'Share to feed'**
  String get sdShareFeed;

  /// No description provided for @sdNew.
  ///
  /// In en, this message translates to:
  /// **'New'**
  String get sdNew;

  /// No description provided for @sdFromPrice.
  ///
  /// In en, this message translates to:
  /// **'From {price}'**
  String sdFromPrice(String price);

  /// No description provided for @sdStatRating.
  ///
  /// In en, this message translates to:
  /// **'Rating'**
  String get sdStatRating;

  /// No description provided for @sdStatServices.
  ///
  /// In en, this message translates to:
  /// **'Services'**
  String get sdStatServices;

  /// No description provided for @sdStatSwaps.
  ///
  /// In en, this message translates to:
  /// **'Swaps'**
  String get sdStatSwaps;

  /// No description provided for @sdYourProvider.
  ///
  /// In en, this message translates to:
  /// **'Your provider'**
  String get sdYourProvider;

  /// No description provided for @sdMemberSince.
  ///
  /// In en, this message translates to:
  /// **'On LifeKit since {date}'**
  String sdMemberSince(String date);

  /// No description provided for @sdViewProfile.
  ///
  /// In en, this message translates to:
  /// **'View profile'**
  String get sdViewProfile;

  /// No description provided for @sdAskShort.
  ///
  /// In en, this message translates to:
  /// **'Ask'**
  String get sdAskShort;

  /// No description provided for @sdReadMore.
  ///
  /// In en, this message translates to:
  /// **'Read more'**
  String get sdReadMore;

  /// No description provided for @sdShowLess.
  ///
  /// In en, this message translates to:
  /// **'Show less'**
  String get sdShowLess;

  /// No description provided for @sdPricesTitle.
  ///
  /// In en, this message translates to:
  /// **'Prices & options'**
  String get sdPricesTitle;

  /// No description provided for @sdOptionsCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 option} other{{count} options}}'**
  String sdOptionsCount(int count);

  /// No description provided for @sdFactFixed.
  ///
  /// In en, this message translates to:
  /// **'Fixed price'**
  String get sdFactFixed;

  /// No description provided for @sdFactFixedSub.
  ///
  /// In en, this message translates to:
  /// **'One clear price, no surprises'**
  String get sdFactFixedSub;

  /// No description provided for @sdFactHourly.
  ///
  /// In en, this message translates to:
  /// **'Priced per hour'**
  String get sdFactHourly;

  /// No description provided for @sdFactHourlySub.
  ///
  /// In en, this message translates to:
  /// **'Choose how many hours when you book'**
  String get sdFactHourlySub;

  /// No description provided for @sdFactOptions.
  ///
  /// In en, this message translates to:
  /// **'Pick what you need'**
  String get sdFactOptions;

  /// No description provided for @sdFactWhere.
  ///
  /// In en, this message translates to:
  /// **'Where'**
  String get sdFactWhere;

  /// No description provided for @sdFactHome.
  ///
  /// In en, this message translates to:
  /// **'Comes to you'**
  String get sdFactHome;

  /// No description provided for @sdFactOutdoor.
  ///
  /// In en, this message translates to:
  /// **'Meets outdoors'**
  String get sdFactOutdoor;

  /// No description provided for @sdFactBoth.
  ///
  /// In en, this message translates to:
  /// **'Your place or outdoors'**
  String get sdFactBoth;

  /// No description provided for @sdFactConfirm.
  ///
  /// In en, this message translates to:
  /// **'Request, then confirm'**
  String get sdFactConfirm;

  /// No description provided for @sdFactConfirmSub.
  ///
  /// In en, this message translates to:
  /// **'{name} confirms your time before it\'s booked'**
  String sdFactConfirmSub(String name);

  /// No description provided for @sdFactCancel.
  ///
  /// In en, this message translates to:
  /// **'Free cancellation'**
  String get sdFactCancel;

  /// No description provided for @sdFactCancelSub.
  ///
  /// In en, this message translates to:
  /// **'Up to {hours} h before the start'**
  String sdFactCancelSub(int hours);

  /// No description provided for @sdFactPay.
  ///
  /// In en, this message translates to:
  /// **'Pay the provider directly'**
  String get sdFactPay;

  /// No description provided for @sdFactPaySub.
  ///
  /// In en, this message translates to:
  /// **'As agreed with the provider'**
  String get sdFactPaySub;

  /// No description provided for @sdGoodToKnow.
  ///
  /// In en, this message translates to:
  /// **'Good to know'**
  String get sdGoodToKnow;

  /// No description provided for @sdNoSchedule.
  ///
  /// In en, this message translates to:
  /// **'Working hours aren\'t set yet. Send a request and {name} will confirm a time.'**
  String sdNoSchedule(String name);

  /// No description provided for @sdAvailableToday.
  ///
  /// In en, this message translates to:
  /// **'Available today · {hours}'**
  String sdAvailableToday(String hours);

  /// No description provided for @sdNotToday.
  ///
  /// In en, this message translates to:
  /// **'Not working today'**
  String get sdNotToday;

  /// No description provided for @sdNextDay.
  ///
  /// In en, this message translates to:
  /// **'next: {day}'**
  String sdNextDay(String day);

  /// No description provided for @sdDayOff.
  ///
  /// In en, this message translates to:
  /// **'Day off'**
  String get sdDayOff;

  /// No description provided for @sdSeeAll.
  ///
  /// In en, this message translates to:
  /// **'See all'**
  String get sdSeeAll;

  /// No description provided for @sdSeeAllReviews.
  ///
  /// In en, this message translates to:
  /// **'See all {count} reviews'**
  String sdSeeAllReviews(int count);

  /// No description provided for @sdMoreFrom.
  ///
  /// In en, this message translates to:
  /// **'More from {name}'**
  String sdMoreFrom(String name);

  /// No description provided for @sdStartingAt.
  ///
  /// In en, this message translates to:
  /// **'Starting at'**
  String get sdStartingAt;

  /// No description provided for @sdYourListing.
  ///
  /// In en, this message translates to:
  /// **'Your listing'**
  String get sdYourListing;

  /// No description provided for @sdLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t load this listing. Check your connection and try again.'**
  String get sdLoadFailed;

  /// No description provided for @sdTryAgain.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get sdTryAgain;

  /// No description provided for @bkLegendOpen.
  ///
  /// In en, this message translates to:
  /// **'Working day'**
  String get bkLegendOpen;

  /// No description provided for @bkLegendClosed.
  ///
  /// In en, this message translates to:
  /// **'Day off'**
  String get bkLegendClosed;

  /// No description provided for @bkStepDate.
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get bkStepDate;

  /// No description provided for @bkStepTime.
  ///
  /// In en, this message translates to:
  /// **'Time'**
  String get bkStepTime;

  /// No description provided for @bkStepDetails.
  ///
  /// In en, this message translates to:
  /// **'Details'**
  String get bkStepDetails;

  /// No description provided for @bkPickTime.
  ///
  /// In en, this message translates to:
  /// **'Pick a time'**
  String get bkPickTime;

  /// No description provided for @bkWorkingHours.
  ///
  /// In en, this message translates to:
  /// **'Working hours {hours}'**
  String bkWorkingHours(String hours);

  /// No description provided for @bkOtherTime.
  ///
  /// In en, this message translates to:
  /// **'Other time'**
  String get bkOtherTime;

  /// No description provided for @bkSlotsFree.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 time free} other{{count} times free}}'**
  String bkSlotsFree(int count);

  /// No description provided for @bkDayFull.
  ///
  /// In en, this message translates to:
  /// **'This day is fully booked'**
  String get bkDayFull;

  /// No description provided for @bkWithProvider.
  ///
  /// In en, this message translates to:
  /// **'with {name}'**
  String bkWithProvider(String name);

  /// No description provided for @bkSelectedCount.
  ///
  /// In en, this message translates to:
  /// **'{count} selected'**
  String bkSelectedCount(int count);

  /// No description provided for @bkDuration.
  ///
  /// In en, this message translates to:
  /// **'Duration'**
  String get bkDuration;

  /// No description provided for @bkHours.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 hour} other{{count} hours}}'**
  String bkHours(int count);

  /// No description provided for @bkSummaryTitle.
  ///
  /// In en, this message translates to:
  /// **'Your booking'**
  String get bkSummaryTitle;

  /// No description provided for @bkSummaryWhen.
  ///
  /// In en, this message translates to:
  /// **'When'**
  String get bkSummaryWhen;

  /// No description provided for @bkSummaryWhat.
  ///
  /// In en, this message translates to:
  /// **'What'**
  String get bkSummaryWhat;

  /// No description provided for @bkSummaryWhere.
  ///
  /// In en, this message translates to:
  /// **'Where'**
  String get bkSummaryWhere;

  /// No description provided for @bkFeeNote.
  ///
  /// In en, this message translates to:
  /// **'Plus a {percent}% LifeKit service fee, shown at checkout.'**
  String bkFeeNote(String percent);

  /// No description provided for @bkNextTitle.
  ///
  /// In en, this message translates to:
  /// **'What happens next'**
  String get bkNextTitle;

  /// No description provided for @bkNext1.
  ///
  /// In en, this message translates to:
  /// **'Check your cart and send the request'**
  String get bkNext1;

  /// No description provided for @bkNext2.
  ///
  /// In en, this message translates to:
  /// **'{name} confirms the time'**
  String bkNext2(String name);

  /// No description provided for @bkNext3.
  ///
  /// In en, this message translates to:
  /// **'Meet {name} and pay them directly'**
  String bkNext3(String name);

  /// No description provided for @ppShare.
  ///
  /// In en, this message translates to:
  /// **'Share profile'**
  String get ppShare;

  /// No description provided for @ppStatReviews.
  ///
  /// In en, this message translates to:
  /// **'Reviews'**
  String get ppStatReviews;

  /// No description provided for @ppAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get ppAll;

  /// No description provided for @ppNoServicesBody.
  ///
  /// In en, this message translates to:
  /// **'{name} hasn\'t listed any services yet. Check back soon.'**
  String ppNoServicesBody(String name);

  /// No description provided for @ppNoReviewsTitle.
  ///
  /// In en, this message translates to:
  /// **'No reviews yet'**
  String get ppNoReviewsTitle;

  /// No description provided for @ppNoReviewsBody.
  ///
  /// In en, this message translates to:
  /// **'Book {name} and be the first to share how it went.'**
  String ppNoReviewsBody(String name);

  /// No description provided for @stTitle.
  ///
  /// In en, this message translates to:
  /// **'Services'**
  String get stTitle;

  /// No description provided for @stSubtitle.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{Services to book or swap} =1{1 service to book or swap} other{{count} services to book or swap}}'**
  String stSubtitle(int count);

  /// No description provided for @stSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search services, people, places'**
  String get stSearchHint;

  /// No description provided for @stModeBook.
  ///
  /// In en, this message translates to:
  /// **'Book'**
  String get stModeBook;

  /// No description provided for @stModeSwap.
  ///
  /// In en, this message translates to:
  /// **'Swap'**
  String get stModeSwap;

  /// No description provided for @stSort.
  ///
  /// In en, this message translates to:
  /// **'Sort'**
  String get stSort;

  /// No description provided for @stSortBy.
  ///
  /// In en, this message translates to:
  /// **'Sort by'**
  String get stSortBy;

  /// No description provided for @stSortRecommended.
  ///
  /// In en, this message translates to:
  /// **'Recommended'**
  String get stSortRecommended;

  /// No description provided for @stSortTopRated.
  ///
  /// In en, this message translates to:
  /// **'Top rated'**
  String get stSortTopRated;

  /// No description provided for @stSortPriceLow.
  ///
  /// In en, this message translates to:
  /// **'Price: low to high'**
  String get stSortPriceLow;

  /// No description provided for @stSortPriceHigh.
  ///
  /// In en, this message translates to:
  /// **'Price: high to low'**
  String get stSortPriceHigh;

  /// No description provided for @stSortNewest.
  ///
  /// In en, this message translates to:
  /// **'Newest'**
  String get stSortNewest;

  /// No description provided for @stFeatured.
  ///
  /// In en, this message translates to:
  /// **'Featured'**
  String get stFeatured;

  /// No description provided for @stCategories.
  ///
  /// In en, this message translates to:
  /// **'Categories'**
  String get stCategories;

  /// No description provided for @stShelfTopRated.
  ///
  /// In en, this message translates to:
  /// **'Top rated'**
  String get stShelfTopRated;

  /// No description provided for @stShelfSwap.
  ///
  /// In en, this message translates to:
  /// **'Open to swap'**
  String get stShelfSwap;

  /// No description provided for @stShelfSwapSub.
  ///
  /// In en, this message translates to:
  /// **'Trade a skill instead of paying'**
  String get stShelfSwapSub;

  /// No description provided for @stShelfNew.
  ///
  /// In en, this message translates to:
  /// **'New on LifeKit'**
  String get stShelfNew;

  /// No description provided for @stResults.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No results} =1{1 result} other{{count} results}}'**
  String stResults(int count);

  /// No description provided for @stClear.
  ///
  /// In en, this message translates to:
  /// **'Clear filters'**
  String get stClear;

  /// No description provided for @stEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'Nothing matches yet'**
  String get stEmptyTitle;

  /// No description provided for @stEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Try another word, category or sort.'**
  String get stEmptyBody;

  /// No description provided for @stBannerTitle.
  ///
  /// In en, this message translates to:
  /// **'LifeKit Services'**
  String get stBannerTitle;

  /// No description provided for @stBannerBody.
  ///
  /// In en, this message translates to:
  /// **'Every service in one place: book it or swap for it.'**
  String get stBannerBody;

  /// No description provided for @lsUnitFixed.
  ///
  /// In en, this message translates to:
  /// **'fixed price'**
  String get lsUnitFixed;

  /// No description provided for @catTitle.
  ///
  /// In en, this message translates to:
  /// **'All categories'**
  String get catTitle;

  /// No description provided for @catSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search e.g. cleaning, nails, tutor…'**
  String get catSearchHint;

  /// No description provided for @catInParent.
  ///
  /// In en, this message translates to:
  /// **'in {parent}'**
  String catInParent(String parent);

  /// No description provided for @stBannerCta.
  ///
  /// In en, this message translates to:
  /// **'Start shopping'**
  String get stBannerCta;

  /// No description provided for @grpAskToJoin.
  ///
  /// In en, this message translates to:
  /// **'Ask to join'**
  String get grpAskToJoin;

  /// No description provided for @grpRequestSent.
  ///
  /// In en, this message translates to:
  /// **'Request sent. An admin will review it.'**
  String get grpRequestSent;

  /// No description provided for @grpRequestPending.
  ///
  /// In en, this message translates to:
  /// **'Requested · tap to cancel'**
  String get grpRequestPending;

  /// No description provided for @grpRequestCancelled.
  ///
  /// In en, this message translates to:
  /// **'Request cancelled.'**
  String get grpRequestCancelled;

  /// No description provided for @grpPrivateTitle.
  ///
  /// In en, this message translates to:
  /// **'This group is private'**
  String get grpPrivateTitle;

  /// No description provided for @grpPrivateBody.
  ///
  /// In en, this message translates to:
  /// **'Only members can see posts and send messages. Ask to join and an admin will let you in.'**
  String get grpPrivateBody;

  /// No description provided for @grpPendingTitle.
  ///
  /// In en, this message translates to:
  /// **'Request sent'**
  String get grpPendingTitle;

  /// No description provided for @grpPendingBody.
  ///
  /// In en, this message translates to:
  /// **'An admin will review your request. We\'ll notify you when you\'re in.'**
  String get grpPendingBody;

  /// No description provided for @grpRequestsWaiting.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 person wants to join} other{{count} people want to join}}'**
  String grpRequestsWaiting(int count);

  /// No description provided for @grpReview.
  ///
  /// In en, this message translates to:
  /// **'Review'**
  String get grpReview;

  /// No description provided for @grpRequestsTitle.
  ///
  /// In en, this message translates to:
  /// **'Join requests'**
  String get grpRequestsTitle;

  /// No description provided for @grpNoRequests.
  ///
  /// In en, this message translates to:
  /// **'No requests right now.'**
  String get grpNoRequests;

  /// No description provided for @grpApprove.
  ///
  /// In en, this message translates to:
  /// **'Approve'**
  String get grpApprove;

  /// No description provided for @grpDecline.
  ///
  /// In en, this message translates to:
  /// **'Decline'**
  String get grpDecline;

  /// No description provided for @grpPrivate.
  ///
  /// In en, this message translates to:
  /// **'Private'**
  String get grpPrivate;

  /// No description provided for @grpPublic.
  ///
  /// In en, this message translates to:
  /// **'Public'**
  String get grpPublic;

  /// No description provided for @checkoutCardNowLabel.
  ///
  /// In en, this message translates to:
  /// **'Held on your card now'**
  String get checkoutCardNowLabel;

  /// No description provided for @checkoutProviderLater.
  ///
  /// In en, this message translates to:
  /// **'+ {amount} ₾ to your provider, after the service'**
  String checkoutProviderLater(String amount);

  /// No description provided for @checkoutPayProviderTitle.
  ///
  /// In en, this message translates to:
  /// **'Pay your provider directly'**
  String get checkoutPayProviderTitle;

  /// No description provided for @checkoutPayProviderBody.
  ///
  /// In en, this message translates to:
  /// **'Pay your provider directly after the service is done. This amount is not charged to your card.'**
  String get checkoutPayProviderBody;

  /// No description provided for @checkoutProviderPrice.
  ///
  /// In en, this message translates to:
  /// **'Provider\'s price'**
  String get checkoutProviderPrice;

  /// No description provided for @checkoutHowPayProvider.
  ///
  /// In en, this message translates to:
  /// **'How will you pay the provider?'**
  String get checkoutHowPayProvider;

  /// No description provided for @checkoutPayMethod.
  ///
  /// In en, this message translates to:
  /// **'Payment method'**
  String get checkoutPayMethod;

  /// No description provided for @checkoutTransferNote.
  ///
  /// In en, this message translates to:
  /// **'You\'ll see the provider\'s bank details once they confirm your booking.'**
  String get checkoutTransferNote;

  /// No description provided for @checkoutFeeTitle.
  ///
  /// In en, this message translates to:
  /// **'LifeKit booking fee'**
  String get checkoutFeeTitle;

  /// No description provided for @checkoutAgreeText.
  ///
  /// In en, this message translates to:
  /// **'I agree to the LifeKit Terms of Service and Privacy Policy, including the cancellation and refund policy.'**
  String get checkoutAgreeText;

  /// No description provided for @checkoutTermsLink.
  ///
  /// In en, this message translates to:
  /// **'Terms of Service'**
  String get checkoutTermsLink;

  /// No description provided for @checkoutPrivacyLink.
  ///
  /// In en, this message translates to:
  /// **'Privacy Policy'**
  String get checkoutPrivacyLink;

  /// No description provided for @checkoutSupportNote.
  ///
  /// In en, this message translates to:
  /// **'Support and dispute help cover bookings made in LifeKit only.'**
  String get checkoutSupportNote;

  /// No description provided for @checkoutAgreeFirst.
  ///
  /// In en, this message translates to:
  /// **'Please tick the box to agree to the Terms and Privacy Policy.'**
  String get checkoutAgreeFirst;

  /// No description provided for @checkoutPayFeeButton.
  ///
  /// In en, this message translates to:
  /// **'Pay {amount} ₾ booking fee'**
  String checkoutPayFeeButton(String amount);

  /// No description provided for @aboutTitle.
  ///
  /// In en, this message translates to:
  /// **'About LifeKit'**
  String get aboutTitle;

  /// No description provided for @aboutTagline.
  ///
  /// In en, this message translates to:
  /// **'Trusted local help, services and people in Georgia.'**
  String get aboutTagline;

  /// No description provided for @aboutCompanyTitle.
  ///
  /// In en, this message translates to:
  /// **'Company'**
  String get aboutCompanyTitle;

  /// No description provided for @aboutOperator.
  ///
  /// In en, this message translates to:
  /// **'Operator of LifeKit'**
  String get aboutOperator;

  /// No description provided for @aboutIdCode.
  ///
  /// In en, this message translates to:
  /// **'Identification code'**
  String get aboutIdCode;

  /// No description provided for @aboutAddressLabel.
  ///
  /// In en, this message translates to:
  /// **'Legal address'**
  String get aboutAddressLabel;

  /// No description provided for @aboutAddress.
  ///
  /// In en, this message translates to:
  /// **'16 Niko Ketskhoveli Street, Tbilisi, Georgia'**
  String get aboutAddress;

  /// No description provided for @aboutPhone.
  ///
  /// In en, this message translates to:
  /// **'Phone'**
  String get aboutPhone;

  /// No description provided for @aboutEmail.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get aboutEmail;

  /// No description provided for @aboutWebsite.
  ///
  /// In en, this message translates to:
  /// **'Website'**
  String get aboutWebsite;

  /// No description provided for @aboutPaymentsNote.
  ///
  /// In en, this message translates to:
  /// **'Booking fees are processed by Flitt (Tpay LLC, TBC Bank group). LifeKit never sees or stores your card details.'**
  String get aboutPaymentsNote;

  /// No description provided for @aboutLegal.
  ///
  /// In en, this message translates to:
  /// **'Legal'**
  String get aboutLegal;

  /// No description provided for @favTitle.
  ///
  /// In en, this message translates to:
  /// **'Favourite providers'**
  String get favTitle;

  /// No description provided for @favEmpty.
  ///
  /// In en, this message translates to:
  /// **'No favourites yet. Tap the heart on a provider\'s profile to save them here.'**
  String get favEmpty;

  /// No description provided for @favAdd.
  ///
  /// In en, this message translates to:
  /// **'Save to favourites'**
  String get favAdd;

  /// No description provided for @favRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove from favourites'**
  String get favRemove;

  /// No description provided for @favAdded.
  ///
  /// In en, this message translates to:
  /// **'Saved to favourites'**
  String get favAdded;

  /// No description provided for @favRemoved.
  ///
  /// In en, this message translates to:
  /// **'Removed from favourites'**
  String get favRemoved;

  /// No description provided for @favError.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t update favourites. Please try again.'**
  String get favError;

  /// No description provided for @ppInAppSupport.
  ///
  /// In en, this message translates to:
  /// **'Book through LifeKit to stay covered: support, reviews and dispute help only apply to bookings made in the app.'**
  String get ppInAppSupport;

  /// No description provided for @homeTipSwap.
  ///
  /// In en, this message translates to:
  /// **'You can swap skills with other people on LifeKit, with no money involved.'**
  String get homeTipSwap;

  /// No description provided for @homeTipBookInApp.
  ///
  /// In en, this message translates to:
  /// **'Book in the app to keep support, reviews and dispute help.'**
  String get homeTipBookInApp;

  /// No description provided for @homeTipFavourites.
  ///
  /// In en, this message translates to:
  /// **'Found someone you like? Tap the heart on their profile to save them.'**
  String get homeTipFavourites;

  /// No description provided for @bookingAddressInChat.
  ///
  /// In en, this message translates to:
  /// **'Address will be agreed in chat'**
  String get bookingAddressInChat;

  /// No description provided for @feeNoteHeld.
  ///
  /// In en, this message translates to:
  /// **'{amount} is held on your card, not charged yet. It is charged when the booking is completed, and released if the provider declines or you cancel in time.'**
  String feeNoteHeld(String amount);

  /// No description provided for @feeNoteCharged.
  ///
  /// In en, this message translates to:
  /// **'{amount} was charged to your card.'**
  String feeNoteCharged(String amount);

  /// No description provided for @feeNotePartly.
  ///
  /// In en, this message translates to:
  /// **'{amount} was charged to your card. The rest was released.'**
  String feeNotePartly(String amount);

  /// No description provided for @feeNoteReleased.
  ///
  /// In en, this message translates to:
  /// **'{amount} was released back to your card. Your bank may take a few days to show it.'**
  String feeNoteReleased(String amount);

  /// No description provided for @feeNoteRefunded.
  ///
  /// In en, this message translates to:
  /// **'Your fee was refunded to your card. Your bank may take a few days to show it.'**
  String get feeNoteRefunded;

  /// No description provided for @payChosen.
  ///
  /// In en, this message translates to:
  /// **'Chosen at booking: {method}'**
  String payChosen(String method);

  /// No description provided for @payCashNote.
  ///
  /// In en, this message translates to:
  /// **'Pay in cash directly to the provider on the day.'**
  String get payCashNote;

  /// No description provided for @swapNoMoney.
  ///
  /// In en, this message translates to:
  /// **'Swap, no money'**
  String get swapNoMoney;

  /// No description provided for @sysRequested.
  ///
  /// In en, this message translates to:
  /// **'Booking requested'**
  String get sysRequested;

  /// No description provided for @sysConfirmed.
  ///
  /// In en, this message translates to:
  /// **'Booking confirmed'**
  String get sysConfirmed;

  /// No description provided for @sysTimeReached.
  ///
  /// In en, this message translates to:
  /// **'Service time reached. Please confirm it happened'**
  String get sysTimeReached;

  /// No description provided for @sysCompleted.
  ///
  /// In en, this message translates to:
  /// **'Service marked as completed'**
  String get sysCompleted;

  /// No description provided for @sysCancelled.
  ///
  /// In en, this message translates to:
  /// **'Booking cancelled'**
  String get sysCancelled;

  /// No description provided for @sysLateCancelled.
  ///
  /// In en, this message translates to:
  /// **'Booking cancelled after the free cancellation period'**
  String get sysLateCancelled;

  /// No description provided for @sysDisputed.
  ///
  /// In en, this message translates to:
  /// **'Booking moved to dispute review'**
  String get sysDisputed;

  /// No description provided for @sysRefunded.
  ///
  /// In en, this message translates to:
  /// **'Booking refunded'**
  String get sysRefunded;

  /// No description provided for @sysExpired.
  ///
  /// In en, this message translates to:
  /// **'⌛ This request expired: the provider did not answer before the booking time.'**
  String get sysExpired;

  /// No description provided for @sysSwapAgreed.
  ///
  /// In en, this message translates to:
  /// **'🤝 Skill Swap agreed! No money: you are swapping skills. Use this chat to sort out the details.'**
  String get sysSwapAgreed;

  /// No description provided for @sysSwapCancelled.
  ///
  /// In en, this message translates to:
  /// **'❌ This skill swap was cancelled.'**
  String get sysSwapCancelled;

  /// No description provided for @chatReplyOnWay.
  ///
  /// In en, this message translates to:
  /// **'Hi, I\'m on my way!'**
  String get chatReplyOnWay;

  /// No description provided for @chatReplyPricing.
  ///
  /// In en, this message translates to:
  /// **'Here is my pricing and what is included.'**
  String get chatReplyPricing;

  /// No description provided for @chatReplyToday.
  ///
  /// In en, this message translates to:
  /// **'Thanks for reaching out. I can start today.'**
  String get chatReplyToday;

  /// No description provided for @chatReplyUpdate.
  ///
  /// In en, this message translates to:
  /// **'I just shared an update. Please check and confirm.'**
  String get chatReplyUpdate;

  /// No description provided for @timeShortMin.
  ///
  /// In en, this message translates to:
  /// **'{count} min'**
  String timeShortMin(int count);

  /// No description provided for @timeShortHour.
  ///
  /// In en, this message translates to:
  /// **'{count} h'**
  String timeShortHour(int count);

  /// No description provided for @timeShortDay.
  ///
  /// In en, this message translates to:
  /// **'{count} d'**
  String timeShortDay(int count);

  /// No description provided for @swapHowDiscover.
  ///
  /// In en, this message translates to:
  /// **'🔍 Discover'**
  String get swapHowDiscover;

  /// No description provided for @swapHowDiscoverText.
  ///
  /// In en, this message translates to:
  /// **'Browse services open to swapping or let AI find a good match for your skills.'**
  String get swapHowDiscoverText;

  /// No description provided for @swapHowPropose.
  ///
  /// In en, this message translates to:
  /// **'📋 Propose'**
  String get swapHowPropose;

  /// No description provided for @swapHowProposeText.
  ///
  /// In en, this message translates to:
  /// **'Offer your service and ask for theirs. No money needed.'**
  String get swapHowProposeText;

  /// No description provided for @swapHowSwap.
  ///
  /// In en, this message translates to:
  /// **'🤝 Swap'**
  String get swapHowSwap;

  /// No description provided for @swapHowSwapText.
  ///
  /// In en, this message translates to:
  /// **'You each do your service, then confirm it happened.'**
  String get swapHowSwapText;

  /// No description provided for @swapChipOffers.
  ///
  /// In en, this message translates to:
  /// **'Offers: {title}'**
  String swapChipOffers(String title);

  /// No description provided for @swapChipWants.
  ///
  /// In en, this message translates to:
  /// **'Wants: {title}'**
  String swapChipWants(String title);

  /// No description provided for @swapChipTo.
  ///
  /// In en, this message translates to:
  /// **'To: {title}'**
  String swapChipTo(String title);

  /// No description provided for @swapChipService.
  ///
  /// In en, this message translates to:
  /// **'Service: {title}'**
  String swapChipService(String title);

  /// No description provided for @swapSearchSkill.
  ///
  /// In en, this message translates to:
  /// **'Search for a skill…'**
  String get swapSearchSkill;

  /// No description provided for @swapScan1.
  ///
  /// In en, this message translates to:
  /// **'Looking at providers…'**
  String get swapScan1;

  /// No description provided for @swapScan2.
  ///
  /// In en, this message translates to:
  /// **'Comparing skills…'**
  String get swapScan2;

  /// No description provided for @swapScan3.
  ///
  /// In en, this message translates to:
  /// **'Checking who fits…'**
  String get swapScan3;

  /// No description provided for @swapScan4.
  ///
  /// In en, this message translates to:
  /// **'Ranking matches…'**
  String get swapScan4;

  /// No description provided for @swapScan5.
  ///
  /// In en, this message translates to:
  /// **'Almost there…'**
  String get swapScan5;

  /// No description provided for @esTitle.
  ///
  /// In en, this message translates to:
  /// **'Service title'**
  String get esTitle;

  /// No description provided for @esTitleHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Bridal hair styling'**
  String get esTitleHint;

  /// No description provided for @esTitleRequired.
  ///
  /// In en, this message translates to:
  /// **'Please enter a service title.'**
  String get esTitleRequired;

  /// No description provided for @esUpdated.
  ///
  /// In en, this message translates to:
  /// **'Service updated!'**
  String get esUpdated;

  /// No description provided for @esPricing.
  ///
  /// In en, this message translates to:
  /// **'Pricing'**
  String get esPricing;

  /// No description provided for @esFlatHint.
  ///
  /// In en, this message translates to:
  /// **'Price, e.g. 150'**
  String get esFlatHint;

  /// No description provided for @esHourHint.
  ///
  /// In en, this message translates to:
  /// **'Price per hour, e.g. 50'**
  String get esHourHint;

  /// No description provided for @esDescHint.
  ///
  /// In en, this message translates to:
  /// **'Describe your service and what is included…'**
  String get esDescHint;

  /// No description provided for @esDetails.
  ///
  /// In en, this message translates to:
  /// **'Service details'**
  String get esDetails;

  /// No description provided for @esLocation.
  ///
  /// In en, this message translates to:
  /// **'Location (optional)'**
  String get esLocation;

  /// No description provided for @esLocationHint.
  ///
  /// In en, this message translates to:
  /// **'Address or area'**
  String get esLocationHint;

  /// No description provided for @esHourly.
  ///
  /// In en, this message translates to:
  /// **'Hourly rate'**
  String get esHourly;

  /// No description provided for @esSwapOn.
  ///
  /// In en, this message translates to:
  /// **'Get services by trading your skills'**
  String get esSwapOn;

  /// No description provided for @esSwapOff.
  ///
  /// In en, this message translates to:
  /// **'Turn on to get swap offers'**
  String get esSwapOff;

  /// No description provided for @esVisible.
  ///
  /// In en, this message translates to:
  /// **'Visible to all customers'**
  String get esVisible;

  /// No description provided for @esHidden.
  ///
  /// In en, this message translates to:
  /// **'Hidden from customers'**
  String get esHidden;

  /// No description provided for @cgNameHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Graphic Designers Hub'**
  String get cgNameHint;

  /// No description provided for @cgDescHint.
  ///
  /// In en, this message translates to:
  /// **'What is this group about?'**
  String get cgDescHint;

  /// No description provided for @groupTagGigs.
  ///
  /// In en, this message translates to:
  /// **'Jobs and leads'**
  String get groupTagGigs;

  /// No description provided for @groupTagShowcase.
  ///
  /// In en, this message translates to:
  /// **'Showcase'**
  String get groupTagShowcase;

  /// No description provided for @groupSettings.
  ///
  /// In en, this message translates to:
  /// **'Group settings'**
  String get groupSettings;

  /// No description provided for @groupInfo.
  ///
  /// In en, this message translates to:
  /// **'Group info'**
  String get groupInfo;

  /// No description provided for @groupUpgradeToJoin.
  ///
  /// In en, this message translates to:
  /// **'Upgrade your plan to join “{name}”.'**
  String groupUpgradeToJoin(String name);

  /// No description provided for @ticketPriceX.
  ///
  /// In en, this message translates to:
  /// **'Tickets × {count}'**
  String ticketPriceX(int count);

  /// No description provided for @demandHigh.
  ///
  /// In en, this message translates to:
  /// **'🔥 High demand'**
  String get demandHigh;

  /// No description provided for @demandMedium.
  ///
  /// In en, this message translates to:
  /// **'📈 Medium'**
  String get demandMedium;

  /// No description provided for @wiTitle.
  ///
  /// In en, this message translates to:
  /// **'What brings you here?'**
  String get wiTitle;

  /// No description provided for @wiSub.
  ///
  /// In en, this message translates to:
  /// **'We\'ll set things up around you. You can change your mind anytime.'**
  String get wiSub;

  /// No description provided for @wiFind.
  ///
  /// In en, this message translates to:
  /// **'I need a service'**
  String get wiFind;

  /// No description provided for @wiFindSub.
  ///
  /// In en, this message translates to:
  /// **'Find and book trusted Helpers near you'**
  String get wiFindSub;

  /// No description provided for @wiFindNote.
  ///
  /// In en, this message translates to:
  /// **'No ID check needed'**
  String get wiFindNote;

  /// No description provided for @wiOffer.
  ///
  /// In en, this message translates to:
  /// **'I want to offer services'**
  String get wiOffer;

  /// No description provided for @wiOfferSub.
  ///
  /// In en, this message translates to:
  /// **'Get booked and earn on your own terms'**
  String get wiOfferSub;

  /// No description provided for @wiOfferNote.
  ///
  /// In en, this message translates to:
  /// **'One quick ID check, about 2 minutes'**
  String get wiOfferNote;

  /// No description provided for @wiBoth.
  ///
  /// In en, this message translates to:
  /// **'A bit of both'**
  String get wiBoth;

  /// No description provided for @wiBothSub.
  ///
  /// In en, this message translates to:
  /// **'Book Helpers and share your own skills'**
  String get wiBothSub;

  /// No description provided for @wiPlan.
  ///
  /// In en, this message translates to:
  /// **'Or let Gracy plan your first week'**
  String get wiPlan;

  /// No description provided for @startTitle.
  ///
  /// In en, this message translates to:
  /// **'Get started'**
  String get startTitle;

  /// No description provided for @startProgress.
  ///
  /// In en, this message translates to:
  /// **'{done} of {total} done'**
  String startProgress(int done, int total);

  /// No description provided for @startPhoto.
  ///
  /// In en, this message translates to:
  /// **'Add your photo'**
  String get startPhoto;

  /// No description provided for @startPhotoSub.
  ///
  /// In en, this message translates to:
  /// **'People reply faster to a friendly face'**
  String get startPhotoSub;

  /// No description provided for @startExplore.
  ///
  /// In en, this message translates to:
  /// **'Look around'**
  String get startExplore;

  /// No description provided for @startExploreSub.
  ///
  /// In en, this message translates to:
  /// **'See what Helpers near you offer'**
  String get startExploreSub;

  /// No description provided for @startBook.
  ///
  /// In en, this message translates to:
  /// **'Make your first booking'**
  String get startBook;

  /// No description provided for @startBookSub.
  ///
  /// In en, this message translates to:
  /// **'Pick a service, choose a time, done'**
  String get startBookSub;

  /// No description provided for @startHelper.
  ///
  /// In en, this message translates to:
  /// **'Set up your Helper account'**
  String get startHelper;

  /// No description provided for @startHelperSub.
  ///
  /// In en, this message translates to:
  /// **'Free, and you can still book as before'**
  String get startHelperSub;

  /// No description provided for @startVerify.
  ///
  /// In en, this message translates to:
  /// **'Verify your ID'**
  String get startVerify;

  /// No description provided for @startVerifySub.
  ///
  /// In en, this message translates to:
  /// **'Scan your ID and take a selfie, about 2 minutes'**
  String get startVerifySub;

  /// No description provided for @startService.
  ///
  /// In en, this message translates to:
  /// **'Add your first service'**
  String get startService;

  /// No description provided for @startServiceSub.
  ///
  /// In en, this message translates to:
  /// **'Say what you do, add photos and a price'**
  String get startServiceSub;

  /// No description provided for @startReview.
  ///
  /// In en, this message translates to:
  /// **'Send for approval'**
  String get startReview;

  /// No description provided for @startReviewSub.
  ///
  /// In en, this message translates to:
  /// **'Finish the last steps and we\'ll take a look'**
  String get startReviewSub;

  /// No description provided for @startWaitId.
  ///
  /// In en, this message translates to:
  /// **'We\'re checking your ID'**
  String get startWaitId;

  /// No description provided for @startWaitReview.
  ///
  /// In en, this message translates to:
  /// **'With our team now, usually 1 working day'**
  String get startWaitReview;

  /// No description provided for @startFix.
  ///
  /// In en, this message translates to:
  /// **'Something needs fixing. Tap to see what.'**
  String get startFix;

  /// No description provided for @startNoIdNote.
  ///
  /// In en, this message translates to:
  /// **'You don\'t need an ID check to book. Only Helpers do.'**
  String get startNoIdNote;

  /// No description provided for @startDoneTitle.
  ///
  /// In en, this message translates to:
  /// **'You\'re all set!'**
  String get startDoneTitle;

  /// No description provided for @startDoneClient.
  ///
  /// In en, this message translates to:
  /// **'You know your way around. Enjoy LifeKit.'**
  String get startDoneClient;

  /// No description provided for @startDoneHelper.
  ///
  /// In en, this message translates to:
  /// **'You\'re ready for your first customers. Good luck!'**
  String get startDoneHelper;

  /// No description provided for @startHide.
  ///
  /// In en, this message translates to:
  /// **'Hide'**
  String get startHide;

  /// No description provided for @limGracyTitle.
  ///
  /// In en, this message translates to:
  /// **'Chat with Gracy'**
  String get limGracyTitle;

  /// No description provided for @limGracyBody.
  ///
  /// In en, this message translates to:
  /// **'Gracy is your guide to life in Georgia, and she\'s part of LifeKit Plus.'**
  String get limGracyBody;

  /// No description provided for @limGroupsBody.
  ///
  /// In en, this message translates to:
  /// **'With LifeKit Plus you can create as many groups as you like. Joining is always free.'**
  String get limGroupsBody;

  /// No description provided for @limListingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Room for more services'**
  String get limListingsTitle;

  /// No description provided for @limListingsBody.
  ///
  /// In en, this message translates to:
  /// **'You\'ve used every service slot on your plan. A bigger Helper plan gives you more.'**
  String get limListingsBody;

  /// No description provided for @limWriteTitle.
  ///
  /// In en, this message translates to:
  /// **'Let Gracy write it for you'**
  String get limWriteTitle;

  /// No description provided for @limWriteBody.
  ///
  /// In en, this message translates to:
  /// **'Help with titles, descriptions and prices comes with Helper Plus and Helper Pro.'**
  String get limWriteBody;

  /// No description provided for @limProTitle.
  ///
  /// In en, this message translates to:
  /// **'A Helper Pro tool'**
  String get limProTitle;

  /// No description provided for @limProBody.
  ///
  /// In en, this message translates to:
  /// **'This time-saver comes with Helper Pro.'**
  String get limProBody;

  /// No description provided for @limPlainTitle.
  ///
  /// In en, this message translates to:
  /// **'Not part of your account'**
  String get limPlainTitle;

  /// No description provided for @limPlainGracy.
  ///
  /// In en, this message translates to:
  /// **'Gracy\'s chat isn\'t included. You can still search, book, message Helpers and join groups, all for free.'**
  String get limPlainGracy;

  /// No description provided for @limPlainGroups.
  ///
  /// In en, this message translates to:
  /// **'You\'ve created all the groups your account allows. You can still join as many as you like.'**
  String get limPlainGroups;

  /// No description provided for @limPlainListings.
  ///
  /// In en, this message translates to:
  /// **'All your service slots are in use. Edit or remove one to add another.'**
  String get limPlainListings;

  /// No description provided for @limPlainWrite.
  ///
  /// In en, this message translates to:
  /// **'Writing help isn\'t included. A short description in your own words works great too.'**
  String get limPlainWrite;

  /// No description provided for @limPlainPro.
  ///
  /// In en, this message translates to:
  /// **'This tool isn\'t included. Everything else works as usual.'**
  String get limPlainPro;

  /// No description provided for @limFind.
  ///
  /// In en, this message translates to:
  /// **'Find a service'**
  String get limFind;

  /// No description provided for @plusActive.
  ///
  /// In en, this message translates to:
  /// **'You\'re on LifeKit Plus'**
  String get plusActive;

  /// No description provided for @plusUntil.
  ///
  /// In en, this message translates to:
  /// **'Active until {date}'**
  String plusUntil(String date);

  /// No description provided for @aiFreeBannerPlain.
  ///
  /// In en, this message translates to:
  /// **'Gracy\'s chat isn\'t part of your account. Everything else is yours to use.'**
  String get aiFreeBannerPlain;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'ka', 'ru'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'ka':
      return AppLocalizationsKa();
    case 'ru':
      return AppLocalizationsRu();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
