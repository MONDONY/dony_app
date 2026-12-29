import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:dony/core/design/widgets/dony_feedback_button.dart';
import 'package:dony/core/di/ai_form_draft_injection.dart';
import 'package:dony/core/di/amendment_injection.dart';
import 'package:dony/core/di/envois_refresh_notifier.dart';
import 'package:dony/core/di/payer_account_injection.dart';
import 'package:dony/core/di/pending_search_notifier.dart';
import 'package:dony/core/di/rewards_injection.dart';
import 'package:dony/core/di/supplement_injection.dart';
import 'package:dony/core/network/api_client.dart';
import 'package:dony/core/network/maintenance_signal.dart';
import 'package:dony/core/services/address_autocomplete_service.dart';
import 'package:dony/core/services/ai_consent_service.dart';
import 'package:dony/core/services/analytics_consent_remote.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/core/services/app_badge_service.dart';
import 'package:dony/core/services/block_events_service.dart';
import 'package:dony/core/services/camera_handoff.dart';
import 'package:dony/core/services/consent_prompt.dart';
import 'package:dony/core/services/contact_picker_service.dart';
import 'package:dony/core/services/device_id_service.dart';
import 'package:dony/core/services/error_reporting_service.dart';
import 'package:dony/core/services/external_url_launcher.dart';
import 'package:dony/core/services/feature_flags_service.dart';
import 'package:dony/core/services/firebase_session_probe.dart';
import 'package:dony/core/services/gallery_save_service.dart';
import 'package:dony/core/services/gdpr_helper.dart';
import 'package:dony/core/services/media_service.dart';
import 'package:dony/core/services/rating_events_service.dart';
import 'package:dony/core/services/screen_feedback_sender.dart';
import 'package:dony/core/services/store_review_service.dart';
import 'package:dony/core/services/trip_arrival_events_service.dart';
import 'package:dony/core/services/trip_bids_events_service.dart';
import 'package:dony/core/storage/form_draft_cubit.dart';
import 'package:dony/core/storage/form_draft_store.dart';
import 'package:dony/core/storage/hive_service.dart';
import 'package:dony/features/activation/bloc/activation_cubit.dart';
import 'package:dony/features/activation/bloc/intent_cubit.dart';
import 'package:dony/features/activation/data/activation_repository.dart';
import 'package:dony/features/activation/data/models/activation_status.dart';
import 'package:dony/features/ai_form_draft/data/speech_service.dart';
import 'package:dony/features/app_update/bloc/app_update_prompt_cubit.dart';
import 'package:dony/features/app_update/data/datasources/app_update_remote_config_datasource.dart';
import 'package:dony/features/app_update/data/datasources/remote_config_interval_store.dart';
import 'package:dony/features/app_update/data/services/app_update_service.dart';
import 'package:dony/features/app_update/data/services/app_update_snooze_store.dart';
import 'package:dony/features/assistant/bloc/assistant_bloc.dart';
import 'package:dony/features/assistant/bloc/assistant_voice_cubit.dart';
import 'package:dony/features/assistant/data/assistant_repository.dart';
import 'package:dony/features/auth/bloc/active_role_cubit.dart';
import 'package:dony/features/auth/bloc/analytics_consent_cubit.dart';
import 'package:dony/features/auth/bloc/auth_bloc.dart';
import 'package:dony/features/auth/bloc/country_onboarding_cubit.dart';
import 'package:dony/features/auth/bloc/local_auth_bloc.dart';
import 'package:dony/features/auth/bloc/profile_basics_cubit.dart';
import 'package:dony/features/auth/data/apple_token_revoker.dart';
import 'package:dony/features/auth/data/datasources/auth_remote_datasource.dart';
import 'package:dony/features/auth/data/repositories/auth_repository.dart';
import 'package:dony/features/auth/data/services/local_auth_service.dart';
import 'package:dony/features/billing/bloc/subscription_bloc.dart';
import 'package:dony/features/billing/data/billing_repository.dart';
import 'package:dony/features/calls/bloc/active_call_holder.dart';
import 'package:dony/features/calls/bloc/call_bloc.dart';
import 'package:dony/features/calls/bloc/call_lock_screen_cubit.dart';
import 'package:dony/features/calls/data/call_gateway.dart';
import 'package:dony/features/calls/data/call_lock_screen_service.dart';
import 'package:dony/features/calls/data/call_session_service.dart';
import 'package:dony/features/calls/data/datasources/calls_datasource.dart';
import 'package:dony/features/calls/data/repositories/calls_repository.dart';
import 'package:dony/features/calls/data/ringback_tone.dart';
import 'package:dony/features/calls/data/stream_call_gateway.dart';
import 'package:dony/features/calls/data/stream_video_push.dart';
import 'package:dony/features/cancellation/bloc/cancellation_bloc.dart';
import 'package:dony/features/cancellation/bloc/cancellation_fee_config/cancellation_fee_config_cubit.dart';
import 'package:dony/features/cancellation/bloc/cancellation_fee_preview/cancellation_fee_preview_cubit.dart';
import 'package:dony/features/cancellation/bloc/delivery_noshow_procedure/delivery_noshow_procedure_cubit.dart';
import 'package:dony/features/cancellation/data/datasources/cancellation_remote_datasource.dart';
import 'package:dony/features/cancellation/data/repositories/cancellation_repository.dart';
import 'package:dony/features/city/bloc/city_search_bloc.dart';
import 'package:dony/features/city/data/city_datasource.dart';
import 'package:dony/features/city/data/city_repository.dart';
import 'package:dony/features/city/data/recent_city_store.dart';
import 'package:dony/features/company_stores/bloc/carrier_picker_cubit.dart';
import 'package:dony/features/company_stores/bloc/company_invitations_cubit.dart';
import 'package:dony/features/company_stores/bloc/invite_accept_cubit.dart';
import 'package:dony/features/company_stores/bloc/invite_links_cubit.dart';
import 'package:dony/features/company_stores/bloc/member_activity_bloc.dart';
import 'package:dony/features/company_stores/bloc/store_form_cubit.dart';
import 'package:dony/features/company_stores/bloc/stores_bloc.dart';
import 'package:dony/features/company_stores/bloc/team_bloc.dart';
import 'package:dony/features/company_stores/bloc/trip_stores_cubit.dart';
import 'package:dony/features/company_stores/data/datasources/company_stores_datasource.dart';
import 'package:dony/features/company_stores/data/models/store_model.dart';
import 'package:dony/features/company_stores/data/pending_invite_token_store.dart';
import 'package:dony/features/company_stores/data/repositories/company_stores_repository.dart';
import 'package:dony/features/config/data/config_datasource.dart';
import 'package:dony/features/config/data/config_repository.dart';
import 'package:dony/features/connect_onboarding/bloc/bank_account_link_cubit.dart';
import 'package:dony/features/connect_onboarding/bloc/connect_onboarding_bloc.dart';
import 'package:dony/features/connect_onboarding/data/connect_onboarding_datasource.dart';
import 'package:dony/features/connect_onboarding/data/connect_onboarding_repository.dart';
import 'package:dony/features/connectivity/bloc/connectivity_cubit.dart';
import 'package:dony/features/connectivity/data/connectivity_repository.dart';
import 'package:dony/features/content_categories/data/content_category_datasource.dart';
import 'package:dony/features/content_categories/data/content_category_repository.dart';
import 'package:dony/features/corridor_alerts/bloc/corridor_alert_form_cubit.dart';
import 'package:dony/features/corridor_alerts/bloc/corridor_alert_list_bloc.dart';
import 'package:dony/features/corridor_alerts/bloc/corridor_alert_matches_cubit.dart';
import 'package:dony/features/corridor_alerts/bloc/corridor_alert_summary_cubit.dart';
import 'package:dony/features/corridor_alerts/bloc/trip_space_alert_cubit.dart';
import 'package:dony/features/corridor_alerts/data/corridor_alert_repository.dart';
import 'package:dony/features/corridor_alerts/data/models/alert_direction.dart';
import 'package:dony/features/corridor_alerts/data/models/corridor_alert_model.dart';
import 'package:dony/features/corridor_alerts/data/trip_space_alert_repository.dart';
import 'package:dony/features/delivery_addresses/bloc/delivery_address_bloc.dart';
import 'package:dony/features/delivery_addresses/data/datasources/delivery_address_datasource.dart';
import 'package:dony/features/delivery_addresses/data/repositories/delivery_address_repository.dart';
import 'package:dony/features/disputes/bloc/dispute_list_bloc.dart';
import 'package:dony/features/disputes/data/datasources/dispute_remote_datasource.dart';
import 'package:dony/features/disputes/data/repositories/dispute_repository.dart';
import 'package:dony/features/external_parcels/bloc/external_parcel_claim_cubit.dart';
import 'package:dony/features/external_parcels/bloc/external_parcel_form_cubit.dart';
import 'package:dony/features/external_parcels/bloc/external_parcel_share_cubit.dart';
import 'package:dony/features/external_parcels/bloc/my_external_parcels_cubit.dart';
import 'package:dony/features/external_parcels/bloc/trip_external_parcels_cubit.dart';
import 'package:dony/features/external_parcels/data/datasources/external_parcel_datasource.dart';
import 'package:dony/features/external_parcels/data/pending_external_claim_store.dart';
import 'package:dony/features/external_parcels/data/repositories/external_parcel_repository.dart';
import 'package:dony/features/favorites/bloc/favorite_ids_cubit.dart';
import 'package:dony/features/favorites/bloc/favorite_requests_cubit.dart';
import 'package:dony/features/favorites/bloc/favorite_trips_cubit.dart';
import 'package:dony/features/favorites/data/datasources/favorite_remote_datasource.dart';
import 'package:dony/features/favorites/data/favorites_migration.dart';
import 'package:dony/features/favorites/data/repositories/favorite_repository.dart';
import 'package:dony/features/flights/bloc/flight_alert_offers_cubit.dart';
import 'package:dony/features/flights/bloc/flight_alert_updates.dart';
import 'package:dony/features/flights/bloc/flight_alerts_cubit.dart';
import 'package:dony/features/flights/bloc/flight_deals_cubit.dart';
import 'package:dony/features/flights/bloc/flight_link_cubit.dart';
import 'package:dony/features/flights/bloc/flight_places_cubit.dart';
import 'package:dony/features/flights/bloc/flight_route_picker_cubit.dart';
import 'package:dony/features/flights/bloc/flight_search_cubit.dart';
import 'package:dony/features/flights/data/datasources/flight_locator.dart';
import 'package:dony/features/flights/data/datasources/flight_recent_store.dart';
import 'package:dony/features/flights/data/datasources/flights_remote_datasource.dart';
import 'package:dony/features/flights/data/repositories/flights_repository.dart';
import 'package:dony/features/gp_pro/bloc/gp_pro_cubit.dart';
import 'package:dony/features/gp_pro/data/datasources/gp_pro_remote_datasource.dart';
import 'package:dony/features/gp_pro/data/repositories/gp_pro_repository.dart';
import 'package:dony/features/handover_confirmation/bloc/parcel_declaration_cubit.dart';
import 'package:dony/features/handover_confirmation/bloc/pending_confirmation_bloc.dart';
import 'package:dony/features/handover_confirmation/data/repositories/handover_declaration_repository.dart';
import 'package:dony/features/home/bloc/home_experience_cubit.dart';
import 'package:dony/features/home/bloc/home_route_cubit.dart';
import 'package:dony/features/home/data/home_matching_default_store.dart';
import 'package:dony/features/home/data/home_route_repository.dart';
import 'package:dony/features/home/data/people_search_repository.dart';
import 'package:dony/features/home/data/search_recents_store.dart';
import 'package:dony/features/incident_report/bloc/incident_photos_cubit.dart';
import 'package:dony/features/incident_report/bloc/incident_report_cubit.dart';
import 'package:dony/features/incident_report/data/datasources/incident_report_remote_datasource.dart';
import 'package:dony/features/incident_report/data/repositories/incident_report_repository.dart';
import 'package:dony/features/kyc/bloc/kyc_bloc.dart';
import 'package:dony/features/kyc/data/kyc_completion_tracker.dart';
import 'package:dony/features/kyc/data/repositories/kyc_repository.dart';
import 'package:dony/features/likes/bloc/trip_likes_cubit.dart';
import 'package:dony/features/likes/data/datasources/trip_like_remote_datasource.dart';
import 'package:dony/features/likes/data/repositories/trip_like_repository.dart';
import 'package:dony/features/maintenance/bloc/maintenance_cubit.dart';
import 'package:dony/features/maintenance/data/datasources/maintenance_live_datasource.dart';
import 'package:dony/features/maintenance/data/datasources/maintenance_remote_datasource.dart';
import 'package:dony/features/maintenance/data/repositories/maintenance_repository.dart';
import 'package:dony/features/matching/bloc/announcement_bloc.dart';
import 'package:dony/features/matching/bloc/announcement_form_bloc.dart';
import 'package:dony/features/matching/bloc/bid_acceptance_bloc.dart';
import 'package:dony/features/matching/bloc/bid_amendment/amendment_request_cubit.dart';
import 'package:dony/features/matching/bloc/bid_bloc.dart';
import 'package:dony/features/matching/bloc/bid_list_filter_cubit.dart';
import 'package:dony/features/matching/bloc/bid_negotiation_bloc.dart';
import 'package:dony/features/matching/bloc/bid_negotiation_list_bloc.dart';
import 'package:dony/features/matching/bloc/bid_photos_cubit.dart';
import 'package:dony/features/matching/bloc/bid_supplement/supplement_action_cubit.dart';
import 'package:dony/features/matching/bloc/bid_supplement/supplement_commission_flow.dart';
import 'package:dony/features/matching/bloc/bid_supplement/supplement_request_cubit.dart';
import 'package:dony/features/matching/bloc/contact_reveal/contact_reveal_bloc.dart';
import 'package:dony/features/matching/bloc/create_bid_wizard_cubit.dart';
import 'package:dony/features/matching/bloc/habitual_operator_cubit.dart';
import 'package:dony/features/matching/bloc/kg_sold_cubit.dart';
import 'package:dony/features/matching/bloc/mobile_money_payment_bloc.dart';
import 'package:dony/features/matching/bloc/parcel_refusal/parcel_refusal_cubit.dart';
import 'package:dony/features/matching/bloc/pinned_trips_cubit.dart';
import 'package:dony/features/matching/bloc/recipient_change/recipient_change_cubit.dart';
import 'package:dony/features/matching/bloc/recipient_replacement/recipient_replacement_cubit.dart';
import 'package:dony/features/matching/bloc/revenue_details_cubit.dart';
import 'package:dony/features/matching/bloc/shipment_filter_cubit.dart';
import 'package:dony/features/matching/bloc/stats_period_cubit.dart';
import 'package:dony/features/matching/bloc/tools_completion_cubit.dart';
import 'package:dony/features/matching/bloc/traveler_bids_bloc.dart';
import 'package:dony/features/matching/bloc/traveler_tracking_card_cubit.dart';
import 'package:dony/features/matching/bloc/trip_audience_cubit.dart';
import 'package:dony/features/matching/bloc/trip_capacity_cubit.dart';
import 'package:dony/features/matching/bloc/trip_filter_cubit.dart';
import 'package:dony/features/matching/bloc/trip_group_cubit.dart';
import 'package:dony/features/matching/bloc/trip_legs_cubit.dart';
import 'package:dony/features/matching/bloc/trip_missing_fields_cubit.dart';
import 'package:dony/features/matching/bloc/trip_mobile_money_networks_cubit.dart';
import 'package:dony/features/matching/bloc/trip_price_suggestion_cubit.dart';
import 'package:dony/features/matching/bloc/trip_published_item_prices_cubit.dart';
import 'package:dony/features/matching/bloc/trip_recurrence_cubit.dart';
import 'package:dony/features/matching/bloc/trip_series_cubit.dart';
import 'package:dony/features/matching/bloc/trip_wizard/trip_address_suggestions_cubit.dart';
import 'package:dony/features/matching/bloc/trip_wizard/trip_wizard_company_trips_cubit.dart';
import 'package:dony/features/matching/bloc/trip_wizard/trip_wizard_content_catalog_cubit.dart';
import 'package:dony/features/matching/bloc/trip_wizard/trip_wizard_cubit.dart';
import 'package:dony/features/matching/bloc/trip_wizard/trip_wizard_grid_cubit.dart';
import 'package:dony/features/matching/bloc/trip_wizard_experiment_cubit.dart';
import 'package:dony/features/matching/bloc/trips_summary_cubit.dart';
import 'package:dony/features/matching/data/datasources/announcement_remote_datasource.dart';
import 'package:dony/features/matching/data/datasources/bid_amendment_remote_datasource.dart';
import 'package:dony/features/matching/data/datasources/bid_negotiation_remote_datasource.dart';
import 'package:dony/features/matching/data/datasources/bid_remote_datasource.dart';
import 'package:dony/features/matching/data/datasources/bid_supplement_remote_datasource.dart';
import 'package:dony/features/matching/data/datasources/mobile_money_remote_datasource.dart';
import 'package:dony/features/matching/data/datasources/price_suggestion_remote_datasource.dart';
import 'package:dony/features/matching/data/models/announcement_model.dart';
import 'package:dony/features/matching/data/repositories/announcement_repository.dart';
import 'package:dony/features/matching/data/repositories/bid_amendment_repository.dart';
import 'package:dony/features/matching/data/repositories/bid_negotiation_repository.dart';
import 'package:dony/features/matching/data/repositories/bid_repository.dart';
import 'package:dony/features/matching/data/repositories/bid_supplement_repository.dart';
import 'package:dony/features/matching/data/repositories/mobile_money_repository.dart';
import 'package:dony/features/matching/data/repositories/price_suggestion_repository.dart';
import 'package:dony/features/matching/data/repositories/tools_completion_repository.dart';
import 'package:dony/features/messaging/bloc/ask_question/ask_question_cubit.dart';
import 'package:dony/features/messaging/bloc/chat/chat_bloc.dart';
import 'package:dony/features/messaging/bloc/conversation_list/conversation_list_bloc.dart';
import 'package:dony/features/messaging/bloc/conversation_notifications/conversation_notifications_cubit.dart';
import 'package:dony/features/messaging/bloc/conversation_presence/conversation_presence_cubit.dart';
import 'package:dony/features/messaging/bloc/conversation_selection/conversation_selection_cubit.dart';
import 'package:dony/features/messaging/bloc/open/conversation_open_bloc.dart';
import 'package:dony/features/messaging/bloc/voice_playback/voice_playback_cubit.dart';
import 'package:dony/features/messaging/bloc/voice_recorder/voice_recorder_cubit.dart';
import 'package:dony/features/messaging/data/chat_draft_store.dart';
import 'package:dony/features/messaging/data/chat_image_cache.dart';
import 'package:dony/features/messaging/data/chat_voice_cache.dart';
import 'package:dony/features/messaging/data/conversation_repository.dart';
import 'package:dony/features/messaging/data/firestore_chat_repository.dart';
import 'package:dony/features/messaging/data/message_edit_repository.dart';
import 'package:dony/features/messaging/data/models/conversation_model.dart';
import 'package:dony/features/messaging/data/presence_repository.dart';
import 'package:dony/features/messaging/data/presence_signal_service.dart';
import 'package:dony/features/messaging/data/voice_player.dart';
import 'package:dony/features/messaging/data/voice_recorder_service.dart';
import 'package:dony/features/notifications/bloc/announcements_inbox_bloc.dart';
import 'package:dony/features/notifications/bloc/notification_bloc.dart';
import 'package:dony/features/notifications/bloc/notification_detail_cubit.dart';
import 'package:dony/features/notifications/data/fcm_token_retry.dart';
import 'package:dony/features/notifications/data/notification_remote_datasource.dart';
import 'package:dony/features/notifications/data/notification_repository.dart';
import 'package:dony/features/notifications/data/notification_service.dart';
import 'package:dony/features/package_request/bloc/complete_details_bloc.dart';
import 'package:dony/features/package_request/bloc/negotiation_bloc.dart';
import 'package:dony/features/package_request/bloc/negotiation_filter_cubit.dart';
import 'package:dony/features/package_request/bloc/negotiation_list_bloc.dart';
import 'package:dony/features/package_request/bloc/package_request_bloc.dart';
import 'package:dony/features/package_request/bloc/package_request_detail_cubit.dart';
import 'package:dony/features/package_request/bloc/package_request_form_bloc.dart';
import 'package:dony/features/package_request/bloc/package_request_photos_cubit.dart';
import 'package:dony/features/package_request/bloc/package_request_search_bloc.dart';
import 'package:dony/features/package_request/bloc/request_filter_cubit.dart';
import 'package:dony/features/package_request/bloc/request_sender_cubit.dart';
import 'package:dony/features/package_request/data/models/package_request.dart';
import 'package:dony/features/package_request/data/models/package_request_duplicate.dart';
import 'package:dony/features/package_request/data/negotiation_repository.dart';
import 'package:dony/features/package_request/data/package_request_repository.dart';
import 'package:dony/features/package_request/data/price_estimation_repository.dart';
import 'package:dony/features/payments/bloc/mobile_money_account_bloc.dart';
import 'package:dony/features/payments/bloc/payment_bloc.dart';
import 'package:dony/features/payments/cash/bloc/commission_method_bloc.dart';
import 'package:dony/features/payments/cash/data/datasources/commission_method_remote_datasource.dart';
import 'package:dony/features/payments/cash/data/repositories/commission_method_repository.dart';
import 'package:dony/features/payments/data/datasources/mobile_money_account_remote_datasource.dart';
import 'package:dony/features/payments/data/datasources/payment_remote_datasource.dart';
import 'package:dony/features/payments/data/payer_phone_memory.dart';
import 'package:dony/features/payments/data/payment_gateway.dart';
import 'package:dony/features/payments/data/repositories/mobile_money_account_repository.dart';
import 'package:dony/features/payments/data/repositories/payment_repository.dart';
import 'package:dony/features/payments/money/bloc/money_overview_bloc.dart';
import 'package:dony/features/payments/money/bloc/money_trips_cubit.dart';
import 'package:dony/features/payments/money/data/datasources/money_remote_datasource.dart';
import 'package:dony/features/payments/money/data/repositories/money_repository.dart';
import 'package:dony/features/payments/wallet/bloc/wallet_active_currency_cubit.dart';
import 'package:dony/features/payments/wallet/bloc/wallet_bloc.dart';
import 'package:dony/features/payments/wallet/bloc/wallet_eligible_topups_cubit.dart';
import 'package:dony/features/payments/wallet/bloc/wallet_refund_request_cubit.dart';
import 'package:dony/features/payments/wallet/bloc/wallet_refund_requests_list_cubit.dart';
import 'package:dony/features/payments/wallet/bloc/wallet_topup_code_cubit.dart';
import 'package:dony/features/payments/wallet/bloc/wallet_topup_mobile_money_availability_cubit.dart';
import 'package:dony/features/payments/wallet/bloc/wallet_topup_mobile_money_cubit.dart';
import 'package:dony/features/payments/wallet/data/datasources/wallet_remote_datasource.dart';
import 'package:dony/features/payments/wallet/data/repositories/wallet_repository.dart';
import 'package:dony/features/pickup_addresses/bloc/pickup_address_bloc.dart';
import 'package:dony/features/pickup_addresses/data/datasources/pickup_address_datasource.dart';
import 'package:dony/features/pickup_addresses/data/repositories/pickup_address_repository.dart';
import 'package:dony/features/price_grid/bloc/price_grid_bloc.dart';
import 'package:dony/features/price_grid/data/datasources/price_grid_datasource.dart';
import 'package:dony/features/price_grid/data/repositories/price_grid_repository.dart';
import 'package:dony/features/profile/bloc/faq_bloc.dart';
import 'package:dony/features/profile/bloc/gp_pro_showcase_cubit.dart';
import 'package:dony/features/profile/bloc/help_center_bloc.dart';
import 'package:dony/features/profile/bloc/open_listings_cubit.dart';
import 'package:dony/features/profile/bloc/profile_public_bloc.dart';
import 'package:dony/features/profile/bloc/upgrade_to_pro_bloc.dart';
import 'package:dony/features/profile/bloc/user_reviews_cubit.dart';
import 'package:dony/features/profile/bloc/username/username_cubit.dart';
import 'package:dony/features/profile/data/datasources/help_center_remote_config_datasource.dart';
import 'package:dony/features/profile/data/profile_repository.dart';
import 'package:dony/features/profile/data/repositories/help_center_repository.dart';
import 'package:dony/features/publish_gate/bloc/publish_gate_cubit.dart';
import 'package:dony/features/publish_gate/bloc/publish_kyc_gate_cubit.dart';
import 'package:dony/features/publish_gate/data/models/publish_commitments.dart';
import 'package:dony/features/publish_gate/data/repositories/publish_commitment_repository.dart';
import 'package:dony/features/ratings/bloc/delivery_rating_cubit.dart';
import 'package:dony/features/ratings/bloc/my_reviews_bloc.dart';
import 'package:dony/features/ratings/bloc/rating_bloc.dart';
import 'package:dony/features/ratings/bloc/rating_entry_cubit.dart';
import 'package:dony/features/ratings/bloc/rating_prompt_cubit.dart';
import 'package:dony/features/ratings/bloc/rating_queue_bloc.dart';
import 'package:dony/features/ratings/data/rating_entry_resolver.dart';
import 'package:dony/features/ratings/data/rating_prompt_tracker.dart';
import 'package:dony/features/ratings/data/rating_queue_repository.dart';
import 'package:dony/features/ratings/data/rating_repository.dart';
import 'package:dony/features/ratings/data/rating_sheet_throttle.dart';
import 'package:dony/features/receptions/bloc/parcel_link_cubit.dart';
import 'package:dony/features/receptions/bloc/reception_detail_cubit.dart';
import 'package:dony/features/receptions/bloc/receptions_cubit.dart';
import 'package:dony/features/receptions/bloc/receptions_prompt_cubit.dart';
import 'package:dony/features/receptions/data/datasources/reception_remote_datasource.dart';
import 'package:dony/features/receptions/data/receptions_prompt_store.dart';
import 'package:dony/features/receptions/data/repositories/reception_repository.dart';
import 'package:dony/features/recipients/bloc/designate_yadony_user_cubit.dart';
import 'package:dony/features/recipients/bloc/incoming_invitations_cubit.dart';
import 'package:dony/features/recipients/bloc/invite_recipient_cubit.dart';
import 'package:dony/features/recipients/bloc/recipient_bloc.dart';
import 'package:dony/features/recipients/bloc/sent_invitations_cubit.dart';
import 'package:dony/features/recipients/data/datasources/recipient_datasource.dart';
import 'package:dony/features/recipients/data/datasources/recipient_invitation_datasource.dart';
import 'package:dony/features/recipients/data/repositories/recipient_invitation_repository.dart';
import 'package:dony/features/recipients/data/repositories/recipient_repository.dart';
import 'package:dony/features/referral/bloc/referral_bloc.dart';
import 'package:dony/features/referral/data/pending_referral_code_store.dart';
import 'package:dony/features/referral/data/pending_referral_redeemer.dart';
import 'package:dony/features/referral/data/referral_datasource.dart';
import 'package:dony/features/referral/data/referral_repository.dart';
import 'package:dony/features/settings/bloc/accessibility_bloc.dart';
import 'package:dony/features/settings/bloc/account_deletion_bloc.dart';
import 'package:dony/features/settings/bloc/app_preferences_bloc.dart';
import 'package:dony/features/settings/bloc/blocked_users_bloc.dart';
import 'package:dony/features/settings/bloc/business_prefs_bloc.dart';
import 'package:dony/features/settings/bloc/connected_devices_bloc.dart';
import 'package:dony/features/settings/bloc/data_export_bloc.dart';
import 'package:dony/features/settings/bloc/diagnostics_bloc.dart';
import 'package:dony/features/settings/bloc/flight_alerts_pause_cubit.dart';
import 'package:dony/features/settings/bloc/flights_visibility_cubit.dart';
import 'package:dony/features/settings/bloc/language_sync_cubit.dart';
import 'package:dony/features/settings/bloc/notification_prefs_bloc.dart';
import 'package:dony/features/settings/bloc/pin_status_cubit.dart';
import 'package:dony/features/settings/bloc/privacy_settings_bloc.dart';
import 'package:dony/features/settings/data/account_deletion_repository.dart';
import 'package:dony/features/settings/data/connected_devices_datasource.dart';
import 'package:dony/features/settings/data/connected_devices_repository.dart';
import 'package:dony/features/settings/data/datasources/blocked_users_datasource.dart';
import 'package:dony/features/settings/data/datasources/business_prefs_remote_datasource.dart';
import 'package:dony/features/settings/data/datasources/notification_prefs_remote_datasource.dart';
import 'package:dony/features/settings/data/datasources/privacy_settings_datasource.dart';
import 'package:dony/features/settings/data/datasources/user_language_remote_datasource.dart';
import 'package:dony/features/settings/data/repositories/blocked_users_repository.dart';
import 'package:dony/features/settings/data/repositories/business_prefs_repository.dart';
import 'package:dony/features/settings/data/repositories/notification_prefs_repository.dart';
import 'package:dony/features/settings/data/repositories/privacy_settings_repository.dart';
import 'package:dony/features/settings/data/repositories/user_language_repository.dart';
import 'package:dony/features/shopping/bloc/shopping_account_flag/shopping_account_flag_cubit.dart';
import 'package:dony/features/shopping/bloc/shopping_address_cubit.dart';
import 'package:dony/features/shopping/bloc/shopping_cart_checks_cubit.dart';
import 'package:dony/features/shopping/bloc/shopping_consent_cubit.dart';
import 'package:dony/features/shopping/bloc/shopping_departures_cubit.dart';
import 'package:dony/features/shopping/bloc/shopping_home_cubit.dart';
import 'package:dony/features/shopping/bloc/shopping_merchants_cubit.dart';
import 'package:dony/features/shopping/bloc/shopping_next_trip_cubit.dart';
import 'package:dony/features/shopping/bloc/shopping_ongoing_cubit.dart';
import 'package:dony/features/shopping/bloc/shopping_option_draft_cubit.dart';
import 'package:dony/features/shopping/bloc/shopping_option_form_cubit.dart';
import 'package:dony/features/shopping/bloc/shopping_order_cubit.dart';
import 'package:dony/features/shopping/bloc/shopping_parcel_tab_cubit.dart';
import 'package:dony/features/shopping/bloc/shopping_parcel_unread_cubit.dart';
import 'package:dony/features/shopping/bloc/shopping_proposal_cubit.dart';
import 'package:dony/features/shopping/bloc/shopping_reception_cubit.dart';
import 'package:dony/features/shopping/bloc/shopping_selection_cubit.dart';
import 'package:dony/features/shopping/bloc/shopping_site_card_cubit.dart';
import 'package:dony/features/shopping/bloc/shopping_site_cubit.dart';
import 'package:dony/features/shopping/bloc/shopping_trip_check_cubit.dart';
import 'package:dony/features/shopping/bloc/shopping_trip_option_cubit.dart';
import 'package:dony/features/shopping/bloc/shopping_trips_cubit.dart';
import 'package:dony/features/shopping/bloc/stray_arrival_cubit.dart';
import 'package:dony/features/shopping/data/shopping_cart_checks_vault.dart';
import 'package:dony/features/shopping/data/shopping_destination_memory.dart';
import 'package:dony/features/shopping/data/shopping_image_fetcher.dart';
import 'package:dony/features/shopping/data/shopping_merchants_datasource.dart';
import 'package:dony/features/shopping/data/shopping_merchants_repository.dart';
import 'package:dony/features/shopping/data/shopping_remote_datasource.dart';
import 'package:dony/features/shopping/data/shopping_repository.dart';
import 'package:dony/features/shopping/data/shopping_selection_vault.dart';
import 'package:dony/features/shopping/domain/shopping_parcel_tabs.dart';
import 'package:dony/features/store_work/bloc/carrier_trip_detail_cubit.dart';
import 'package:dony/features/store_work/bloc/carrier_trips_cubit.dart';
import 'package:dony/features/store_work/bloc/memberships_cubit.dart';
import 'package:dony/features/store_work/bloc/parcel_issue_cubit.dart';
import 'package:dony/features/store_work/bloc/store_delivery_cubit.dart';
import 'package:dony/features/store_work/bloc/store_parcels_bloc.dart';
import 'package:dony/features/store_work/bloc/store_scan_cubit.dart';
import 'package:dony/features/store_work/data/datasources/store_work_datasource.dart';
import 'package:dony/features/store_work/data/models/carrier_trip_model.dart';
import 'package:dony/features/store_work/data/repositories/store_work_repository.dart';
import 'package:dony/features/stripe_account/bloc/stripe_account_bloc.dart';
import 'package:dony/features/stripe_account/data/stripe_account_datasource.dart';
import 'package:dony/features/stripe_account/data/stripe_account_repository.dart';
import 'package:dony/features/subscriptions/bloc/subscriptions_bloc.dart';
import 'package:dony/features/subscriptions/bloc/traveler_subscribe_bloc.dart';
import 'package:dony/features/subscriptions/data/subscriptions_remote_datasource.dart';
import 'package:dony/features/subscriptions/data/subscriptions_repository.dart';
import 'package:dony/features/support/bloc/support_bloc.dart';
import 'package:dony/features/support/bloc/support_contact_cubit.dart';
import 'package:dony/features/support/bloc/support_summary_cubit.dart';
import 'package:dony/features/support/bloc/support_unread_cubit.dart';
import 'package:dony/features/support/data/support_live_events.dart';
import 'package:dony/features/support/data/support_repository.dart';
import 'package:dony/features/tax_info/bloc/tax_info_cubit.dart';
import 'package:dony/features/tax_info/bloc/tax_info_prompt_cubit.dart';
import 'package:dony/features/tax_info/bloc/tax_info_session.dart';
import 'package:dony/features/tax_info/data/datasources/tax_info_remote_datasource.dart';
import 'package:dony/features/tax_info/data/repositories/tax_info_repository.dart';
import 'package:dony/features/tracking/bloc/pickup_code_request_cubit.dart';
import 'package:dony/features/tracking/bloc/position_reporter_cubit.dart';
import 'package:dony/features/tracking/bloc/scan_hub_cubit.dart';
import 'package:dony/features/tracking/bloc/suivi_cubit.dart';
import 'package:dony/features/tracking/bloc/suivi_validation_cubit.dart';
import 'package:dony/features/tracking/bloc/tracking_bloc.dart';
import 'package:dony/features/tracking/bloc/tracking_consent_cubit.dart';
import 'package:dony/features/tracking/bloc/trip_depart_cubit.dart';
import 'package:dony/features/tracking/data/offline_sync_service.dart';
import 'package:dony/features/tracking/data/scan_locator.dart';
import 'package:dony/features/tracking/data/tracking_queue_photo_store.dart';
import 'package:dony/features/tracking/data/tracking_repository.dart';
import 'package:dony/features/tracking/data/trip_tracking_repository.dart';
import 'package:dony/features/tracking/presentation/widgets/tracking_consent_sheet.dart';
import 'package:dony/features/traveler_status/bloc/traveler_status_cubit.dart';
import 'package:dony/features/traveler_status/data/traveler_status_remote_datasource.dart';
import 'package:dony/features/traveler_status/data/traveler_status_repository.dart';
import 'package:dony/features/trip_templates/bloc/trip_recurrence_bloc.dart';
import 'package:dony/features/trip_templates/bloc/trip_template_bloc.dart';
import 'package:dony/features/trip_templates/data/datasources/trip_recurrence_datasource.dart';
import 'package:dony/features/trip_templates/data/datasources/trip_template_datasource.dart';
import 'package:dony/features/trip_templates/data/repositories/trip_recurrence_repository.dart';
import 'package:dony/features/trip_templates/data/repositories/trip_template_repository.dart';
import 'package:dony/features/video_modal/bloc/video_modal_bloc.dart';
import 'package:dony/features/video_modal/data/datasources/video_modal_local_datasource.dart';
import 'package:dony/features/video_modal/data/datasources/video_modal_remote_datasource.dart';
import 'package:dony/features/video_modal/data/repositories/video_modal_repository.dart';
import 'package:dony/features/vitrine/bloc/my_vitrine_cubit.dart';
import 'package:dony/features/vitrine/data/repositories/vitrine_repository.dart';
import 'package:dony/features/vitrine/data/vitrine_refresh_notifier.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_stripe/flutter_stripe.dart';
import 'package:get_it/get_it.dart';

final getIt = GetIt.instance;

Future<void> setupDependencies({required String apiBaseUrl}) async {
  // Core
  getIt.registerLazySingleton<HiveService>(() => HiveService());
  getIt.registerLazySingleton<ErrorReportingService>(
    () => ErrorReportingService(const SentryErrorReportingSink()),
  );
  getIt.registerLazySingleton<AnalyticsConsentRemote>(
    () => ApiAnalyticsConsentRemote(getIt<ApiClient>()),
  );
  getIt.registerLazySingleton<AnalyticsService>(
    () => AnalyticsService(
      getIt<HiveService>(),
      remote: getIt<AnalyticsConsentRemote>(),
    ),
  );
  getIt.registerLazySingleton<FeatureFlagsService>(
    () => FeatureFlagsService(getIt<AnalyticsService>()),
  );
  // Singleton : le groupe du test A/B de l'accueil reste le même pour toute
  // la session (lot 1 : mesure seulement, l'écran ne change pas).
  getIt.registerLazySingleton<HomeExperienceCubit>(
    () =>
        HomeExperienceCubit(getIt<FeatureFlagsService>(), getIt<HiveService>()),
  );
  // Singleton : le groupe du test A/B de la création de trajet est lu de façon
  // synchrone par le routeur (`/trips/create`), chargé à la connexion.
  getIt.registerLazySingleton<TripWizardExperimentCubit>(
    () => TripWizardExperimentCubit(
      getIt<FeatureFlagsService>(),
      getIt<HiveService>(),
      analytics: getIt<AnalyticsService>(),
    ),
  );
  getIt.registerLazySingleton<ConsentPrompt>(ConsentPrompt.new);
  getIt.registerLazySingleton<AiConsentService>(
    () => AiConsentService(getIt<HiveService>(), getIt<AnalyticsService>()),
  );
  DonyFeedbackButton.registerAnalyticsResolver(() => getIt<AnalyticsService>());
  getIt.registerLazySingleton<ActiveRoleCubit>(
    () => ActiveRoleCubit(hiveService: getIt<HiveService>()),
  );
  getIt.registerLazySingleton<DeviceIdService>(() => DeviceIdService());
  getIt.registerLazySingleton<FirebaseSessionProbe>(
    () => const FirebaseSessionProbe(),
  );
  getIt.registerLazySingleton<CameraHandoff>(CameraHandoff.new);
  getIt.registerLazySingleton<DonyMediaService>(
    () => DonyMediaService(cameraHandoff: getIt<CameraHandoff>()),
  );
  getIt.registerLazySingleton<ContactPickerService>(
    () => ContactPickerService(),
  );
  // Pont réseau → mode maintenance : le 503 `maintenance` de n'importe quelle
  // requête affiche l'écran de maintenance (MaintenanceCubit).
  getIt.registerLazySingleton<MaintenanceSignal>(MaintenanceSignal.new);
  getIt.registerLazySingleton<ApiClient>(
    () => ApiClient(
      baseUrl: apiBaseUrl,
      deviceIdService: getIt<DeviceIdService>(),
      errorReporter: getIt<ErrorReportingService>(),
      maintenanceSignal: getIt<MaintenanceSignal>(),
    ),
  );

  // Bandeau de statut réseau global (cf. app.dart) — singleton : un seul
  // flux de vérité pour toute l'app, comme AccessibilityBloc/AppPreferencesBloc.
  getIt.registerLazySingleton<ConnectivityRepository>(
    () => ConnectivityRepository(Connectivity(), getIt<ApiClient>().dio),
  );
  getIt.registerLazySingleton<ConnectivityCubit>(
    () => ConnectivityCubit(getIt<ConnectivityRepository>()),
    dispose: (c) => c.close(),
  );

  getIt.registerLazySingleton<NotificationRemoteDatasource>(
    () => NotificationRemoteDatasource(getIt<ApiClient>()),
  );
  getIt.registerLazySingleton<AppBadgeService>(() => AppBadgeService());

  getIt.registerLazySingleton<NotificationRepository>(
    () => NotificationRepository(getIt<NotificationRemoteDatasource>()),
  );
  // Jeton FCM : réessais sur échec passager de Google Play Services
  // (FLUTTER-N1), partagés par les notifications et les appels.
  getIt.registerLazySingleton<FcmTokenRetry>(
    () => FcmTokenRetry(
      reporter: getIt<ErrorReportingService>(),
      connectivityChanges:
          getIt<ConnectivityRepository>().onHasConnectionChanged,
    ),
    dispose: (r) => r.dispose(),
  );
  getIt.registerLazySingleton<NotificationService>(
    () => NotificationService(
      getIt<ApiClient>(),
      getIt<NotificationRepository>(),
      getIt<DeviceIdService>(),
      getIt<ErrorReportingService>(),
      getIt<FirebaseSessionProbe>(),
      null,
      getIt<ConnectivityRepository>().hasConnection,
      getIt<FcmTokenRetry>(),
    ),
    dispose: (s) => s.dispose(),
  );
  getIt.registerFactory<NotificationBloc>(
    () => NotificationBloc(getIt<NotificationRepository>()),
  );
  getIt.registerFactory<AnnouncementsInboxBloc>(
    () => AnnouncementsInboxBloc(
      getIt<NotificationRepository>(),
      getIt<AnalyticsService>(),
    ),
  );
  getIt.registerFactory<NotificationDetailCubit>(
    () => NotificationDetailCubit(
      getIt<NotificationRepository>(),
      getIt<AnalyticsService>(),
    ),
  );

  // Colis à recevoir (lot 2 destinataire)
  getIt.registerLazySingleton<ReceptionRemoteDatasource>(
    () => ReceptionRemoteDatasource(getIt<ApiClient>()),
  );
  getIt.registerLazySingleton<ReceptionRepository>(
    () => ReceptionRepository(getIt<ReceptionRemoteDatasource>()),
  );
  getIt.registerFactory<ReceptionsCubit>(
    () => ReceptionsCubit(
      getIt<ReceptionRepository>(),
      getIt<AnalyticsService>(),
    ),
  );
  getIt.registerFactory<ReceptionsPromptCubit>(
    () => ReceptionsPromptCubit(
      getIt<ReceptionRepository>(),
      ReceptionsPromptStore(() => getIt<HiveService>().userPrefs),
      getIt<AnalyticsService>(),
    ),
  );
  getIt.registerFactory<ReceptionDetailCubit>(
    () => ReceptionDetailCubit(
      getIt<ReceptionRepository>(),
      getIt<AnalyticsService>(),
    ),
  );
  getIt.registerFactory<ParcelLinkCubit>(
    () => ParcelLinkCubit(
      getIt<ReceptionRepository>(),
      getIt<AnalyticsService>(),
    ),
  );
  getIt.registerFactory<RecipientChangeCubit>(
    () =>
        RecipientChangeCubit(getIt<BidRepository>(), getIt<AnalyticsService>()),
  );
  getIt.registerFactory<ParcelRefusalCubit>(
    () => ParcelRefusalCubit(
      getIt<BidRepository>(),
      getIt<DonyMediaService>(),
      getIt<AnalyticsService>(),
    ),
  );
  getIt.registerFactory<SupplementRequestCubit>(
    () => SupplementRequestCubit(
      getIt<BidSupplementRepository>(),
      getIt<DonyMediaService>(),
      getIt<AnalyticsService>(),
      commissionFlow: getIt<SupplementCommissionFlow>(),
    ),
  );
  getIt.registerFactory<AmendmentRequestCubit>(
    () => AmendmentRequestCubit(
      getIt<BidAmendmentRepository>(),
      getIt<AnalyticsService>(),
    ),
  );
  getIt.registerFactory<SupplementActionCubit>(
    () => SupplementActionCubit(
      getIt<BidSupplementRepository>(),
      getIt<AnalyticsService>(),
    ),
  );
  registerAmendmentActionDependencies(getIt);
  registerSupplementPaymentDependencies(getIt);
  getIt.registerFactory<RecipientReplacementCubit>(
    () => RecipientReplacementCubit(
      getIt<BidRepository>(),
      getIt<AnalyticsService>(),
    ),
  );
  getIt.registerLazySingleton<VitrineRefreshNotifier>(
    VitrineRefreshNotifier.new,
  );
  getIt.registerLazySingleton<EnvoisRefreshNotifier>(
    () => EnvoisRefreshNotifier(),
  );
  getIt.registerLazySingleton<PendingSearchNotifier>(
    () => PendingSearchNotifier(),
  );
  getIt.registerLazySingleton<HomeMatchingDefaultStore>(
    () => HomeMatchingDefaultStore(getIt<HiveService>().userPrefs),
  );

  getIt.registerLazySingleton<AddressAutocompleteService>(
    () => AddressAutocompleteService(dio: getIt<ApiClient>().dio),
  );

  getIt.registerLazySingleton<ExternalUrlLauncher>(() => ExternalUrlLauncher());

  getIt.registerLazySingleton<GallerySaveService>(
    () => const GallerySaveService(),
  );

  // Auth
  getIt.registerLazySingleton<AuthRemoteDatasource>(
    () => AuthRemoteDatasource(getIt<ApiClient>()),
  );
  getIt.registerLazySingleton<AuthRepository>(
    () => AuthRepository(getIt<AuthRemoteDatasource>()),
  );
  // Consommée ici par AuthBloc et par AccountDeletionBloc (Settings —
  // Account Deletion, plus bas) : c'est une dépendance d'auth/, pas de
  // settings/.
  getIt.registerLazySingleton<AppleTokenRevoker>(AppleTokenRevoker.new);
  getIt.registerFactory<AuthBloc>(
    () => AuthBloc(
      getIt<AuthRepository>(),
      getIt<LocalAuthService>(),
      analytics: getIt<AnalyticsService>(),
      appleTokenRevoker: getIt<AppleTokenRevoker>(),
      forgetDeviceToken: getIt<NotificationService>().forgetDeviceToken,
    ),
  );
  getIt.registerLazySingleton<ActivationRepository>(
    () => ActivationRepository(getIt<ApiClient>()),
  );
  getIt.registerLazySingleton<ActivationCubit>(
    () => ActivationCubit(
      getIt<ActivationRepository>(),
      getIt<AnalyticsService>(),
    ),
  );
  getIt.registerFactoryParam<
    IntentCubit,
    ({UserIntent? intent, String? destination}),
    void
  >(
    (initial, _) => IntentCubit(
      getIt<ActivationRepository>(),
      getIt<AnalyticsService>(),
      initialIntent: initial.intent,
      initialDestination: initial.destination,
    ),
  );
  getIt.registerFactory<CountryOnboardingCubit>(
    () => CountryOnboardingCubit(
      getIt<BusinessPrefsRepository>(),
      getIt<HiveService>().userPrefs,
      getIt<AnalyticsService>(),
    ),
  );
  getIt.registerFactory<ProfileBasicsCubit>(
    () => ProfileBasicsCubit(
      getIt<AuthRepository>(),
      getIt<BusinessPrefsRepository>(),
      getIt<HiveService>().userPrefs,
      getIt<AnalyticsService>(),
    ),
  );

  getIt.registerFactory<AnalyticsConsentCubit>(
    () => AnalyticsConsentCubit(
      getIt<AnalyticsService>(),
      getIt<ConsentPrompt>(),
      requiresConsent: () =>
          GdprHelper.requiresConsent(prefs: getIt<HiveService>().userPrefs),
    ),
  );

  // Local auth (biometric + PIN)
  getIt.registerLazySingleton<LocalAuthService>(() => LocalAuthService());
  getIt.registerFactory<LocalAuthBloc>(
    () => LocalAuthBloc(
      getIt<LocalAuthService>(),
      getIt<HiveService>().userPrefs,
    ),
  );
  getIt.registerFactory<PinStatusCubit>(
    () => PinStatusCubit(getIt<LocalAuthService>()),
  );

  // KYC
  getIt.registerLazySingleton<KycRepository>(
    () => KycRepository(getIt<ApiClient>()),
  );
  getIt.registerLazySingleton<KycCompletionTracker>(
    () => KycCompletionTracker(getIt<HiveService>().userPrefs),
  );
  getIt.registerFactory<KycBloc>(
    () => KycBloc(
      getIt<KycRepository>(),
      getIt<AnalyticsService>(),
      getIt<ErrorReportingService>(),
      getIt<KycCompletionTracker>(),
    ),
  );

  // Matching — Announcements
  getIt.registerLazySingleton<AnnouncementRemoteDatasource>(
    () => AnnouncementRemoteDatasource(getIt<ApiClient>()),
  );
  getIt.registerLazySingleton<AnnouncementRepository>(
    () => AnnouncementRepository(getIt<AnnouncementRemoteDatasource>()),
  );
  getIt.registerFactory<AnnouncementBloc>(
    () => AnnouncementBloc(
      getIt<AnnouncementRepository>(),
      getIt<AnalyticsService>(),
      tripArrivalEvents: getIt<TripArrivalEventsService>(),
      locator: const ScanLocator(),
      sharingGranted: () => getIt<TrackingConsentCubit>().sharingGranted,
    ),
  );
  getIt.registerFactory<TripsSummaryCubit>(
    () => TripsSummaryCubit(getIt<AnnouncementRepository>()),
  );
  getIt.registerFactory<RevenueDetailsCubit>(
    () => RevenueDetailsCubit(getIt<AnnouncementRepository>()),
  );
  getIt.registerFactory<KgSoldCubit>(
    () => KgSoldCubit(getIt<AnnouncementRepository>()),
  );
  getIt.registerLazySingleton<ToolsCompletionRepository>(
    () => ToolsCompletionRepository(getIt<ApiClient>()),
  );
  getIt.registerFactory<ToolsCompletionCubit>(
    () => ToolsCompletionCubit(
      getIt<ToolsCompletionRepository>(),
      getIt<AnalyticsService>(),
    ),
  );
  getIt.registerFactory<TripLegsCubit>(
    () => TripLegsCubit(getIt<AnalyticsService>()),
  );
  // Étape 1 de la création d'un trajet : récurrence et champs manquants.
  getIt.registerFactory<TripRecurrenceCubit>(
    () => TripRecurrenceCubit(getIt<AnalyticsService>()),
  );
  getIt.registerFactory<TripMissingFieldsCubit>(
    () => TripMissingFieldsCubit(getIt<AnalyticsService>()),
  );
  // Brouillons locaux des formulaires de publication, propres à chaque compte.
  getIt.registerLazySingleton<FormDraftStore>(
    () => FormDraftStore(
      storage: SecureFormDraftStorage(),
      currentUid: () => FirebaseAuth.instance.currentUser?.uid,
    ),
  );
  getIt.registerLazySingleton<PublishCommitmentRepository>(
    () => PublishCommitmentRepository(getIt<ApiClient>()),
  );
  getIt.registerFactoryParam<PublishGateCubit, PublishCommitmentRole, void>(
    (role, _) => PublishGateCubit(
      role: role,
      commitments: getIt<PublishCommitmentRepository>(),
      drafts: getIt<FormDraftStore>(),
      announcements: getIt<AnnouncementRepository>(),
      packageRequests: getIt<PackageRequestRepository>(),
      templates: getIt<TripTemplateRepository>(),
      analytics: getIt<AnalyticsService>(),
    ),
  );
  getIt.registerFactoryParam<PublishKycGateCubit, KycGateSubject, bool>(
    (subject, resumedFromGate) => PublishKycGateCubit(
      subject: subject,
      analytics: getIt<AnalyticsService>(),
      resumedFromGate: resumedFromGate,
    ),
  );
  getIt.registerFactoryParam<FormDraftCubit, FormDraftKind, void>(
    (kind, _) => FormDraftCubit(
      getIt<FormDraftStore>(),
      getIt<AnalyticsService>(),
      kind,
    ),
  );
  getIt.registerFactoryParam<TripSeriesCubit, AnnouncementModel, void>(
    (announcement, _) => TripSeriesCubit(
      announcement,
      getIt<AnnouncementRepository>(),
      getIt<TripTemplateRepository>(),
      getIt<AnalyticsService>(),
    ),
  );
  getIt.registerFactory<HabitualOperatorCubit>(
    () => HabitualOperatorCubit(
      getIt<PayerPhoneMemory>(),
      getIt<AnalyticsService>(),
    ),
  );
  getIt.registerFactory<TripGroupCubit>(
    () => TripGroupCubit(getIt<AnnouncementRepository>()),
  );
  getIt.registerFactory<TripMobileMoneyNetworksCubit>(
    () => TripMobileMoneyNetworksCubit(getIt<AnnouncementRepository>()),
  );
  getIt.registerFactory<TripFilterCubit>(
    () => TripFilterCubit(getIt<AnalyticsService>()),
  );
  getIt.registerFactory<PinnedTripsCubit>(
    () => PinnedTripsCubit(getIt<HiveService>().userPrefs),
  );
  getIt.registerFactory<TripCapacityCubit>(
    () => TripCapacityCubit(
      getIt<AnnouncementRepository>(),
      getIt<AnalyticsService>(),
    ),
  );
  getIt.registerFactory<TripAudienceCubit>(
    () => TripAudienceCubit(
      getIt<AnnouncementRepository>(),
      getIt<AnalyticsService>(),
    ),
  );
  // Singleton partagé : le hub Activités, l'écran Demandes ET le point
  // d'attention de l'onglet Activités (bottom nav) lisent le même décompte de
  // demandes reçues. Un factory par écran laisserait le badge de l'onglet se
  // désynchroniser de la carte du hub.
  getIt.registerLazySingleton<TravelerBidsBloc>(
    () => TravelerBidsBloc(getIt<BidRepository>(), getIt<AnalyticsService>()),
  );
  getIt.registerFactory<StatsPeriodCubit>(StatsPeriodCubit.new);

  // Price Grid
  getIt.registerLazySingleton<PriceGridDatasource>(
    () => PriceGridDatasource(getIt<ApiClient>()),
  );
  getIt.registerLazySingleton<PriceGridRepository>(
    () => PriceGridRepository(getIt<PriceGridDatasource>()),
  );
  getIt.registerFactory<PriceGridBloc>(
    () =>
        PriceGridBloc(getIt<PriceGridRepository>(), getIt<AnalyticsService>()),
  );

  // Matching — prix conseillés d'une route (yadony-back#788)
  getIt.registerLazySingleton<PriceSuggestionRemoteDatasource>(
    () => PriceSuggestionRemoteDatasource(getIt<ApiClient>()),
  );
  getIt.registerLazySingleton<PriceSuggestionRepository>(
    () => PriceSuggestionRepository(getIt<PriceSuggestionRemoteDatasource>()),
  );
  getIt.registerFactory<TripPriceSuggestionCubit>(
    () => TripPriceSuggestionCubit(
      getIt<PriceSuggestionRepository>(),
      getIt<AnalyticsService>(),
    ),
  );
  // Carte « Prix par article » de l'écran de succès d'un trajet publié.
  getIt.registerFactory<TripPublishedItemPricesCubit>(
    () => TripPublishedItemPricesCubit(
      getIt<PriceSuggestionRepository>(),
      getIt<AnalyticsService>(),
    ),
  );

  // Matching — formulaire de publication d'un trajet
  getIt.registerFactory<AnnouncementFormBloc>(
    () => AnnouncementFormBloc(
      priceGridRepository: getIt<PriceGridRepository>(),
      analytics: getIt<AnalyticsService>(),
    ),
  );

  // Matching — Bids
  getIt.registerLazySingleton<BidRemoteDatasource>(
    () => BidRemoteDatasource(getIt<ApiClient>()),
  );
  getIt.registerLazySingleton<BidRepository>(
    () => BidRepository(getIt<BidRemoteDatasource>()),
  );
  // Colis achat en ligne (yadony-back, lot 1).
  getIt.registerLazySingleton<ShoppingRemoteDatasource>(
    () => ShoppingRemoteDatasource(getIt<ApiClient>()),
  );
  getIt.registerLazySingleton<ShoppingRepository>(
    () => ShoppingRepository(
      getIt<ShoppingRemoteDatasource>(),
      getIt<TrackingRepository>(),
      getIt<BidRepository>(),
      // Repli des trajets compatibles sur un back antérieur au lot 3.
      announcements: getIt<AnnouncementRepository>(),
      merchants: getIt<IShoppingMerchantsRepository>(),
    ),
  );
  // Vitrine des boutiques (GET /config/shopping-merchants), repli embarqué.
  getIt.registerLazySingleton<ShoppingMerchantsDatasource>(
    () => ShoppingMerchantsDatasource(getIt<ApiClient>()),
  );
  getIt.registerLazySingleton<IShoppingMerchantsRepository>(
    () => ShoppingMerchantsRepository(getIt<ShoppingMerchantsDatasource>()),
  );
  getIt.registerFactory<ShoppingMerchantsCubit>(
    () => ShoppingMerchantsCubit(getIt<IShoppingMerchantsRepository>()),
  );
  // Drapeau PostHog `shopping-achat-en-ligne` : comptes qui voient le
  // Shopping, en plus de l'interrupteur du back. Singleton : le routeur et la
  // tuile de l'accueil lisent sa valeur de façon synchrone pour toute la
  // session ; chargé à la connexion, remis à zéro à la déconnexion
  // (`app.dart`), relu à chaque rechargement des flags et changement de
  // consentement.
  getIt.registerLazySingleton<ShoppingAccountFlagCubit>(
    () => ShoppingAccountFlagCubit(
      getIt<FeatureFlagsService>(),
      consentChanges: getIt<AnalyticsService>().consentChanges,
    ),
  );
  // Vitrine Shopping (`/shopping`) : recherche, filtre et mesures.
  getIt.registerFactory<ShoppingHomeCubit>(
    () => ShoppingHomeCubit(getIt<AnalyticsService>()),
  );
  // « En cours » de la vitrine : colis à commander, à payer ou en
  // discussion, relus au signal de Mes colis. Rien n'est lu pour un visiteur
  // sans compte.
  getIt.registerFactory<ShoppingOngoingCubit>(
    () => ShoppingOngoingCubit(
      getIt<BidRepository>(),
      getIt<AnalyticsService>(),
      hasRealSession: () =>
          getIt.isRegistered<FirebaseSessionProbe>() &&
          getIt<FirebaseSessionProbe>().hasRealSession,
      refreshSignal: getIt<EnvoisRefreshNotifier>(),
    ),
  );
  // Accueil Shopping : ville de livraison (gardée sur le téléphone), prochains
  // départs et voyageur choisi.
  getIt.registerLazySingleton<ShoppingDestinationMemory>(
    () => ShoppingDestinationMemory(
      hive: getIt.isRegistered<HiveService>() ? getIt<HiveService>() : null,
    ),
  );
  getIt.registerFactory<ShoppingDeparturesCubit>(
    () => ShoppingDeparturesCubit(
      getIt<ShoppingRepository>(),
      getIt<ShoppingDestinationMemory>(),
      getIt<AnalyticsService>(),
    ),
  );
  // Site d'un marchand dans l'app (`/shopping/site`) : état de la page,
  // rappel de paiement (montré une seule fois, mémorisé dans Hive) et
  // mesures.
  getIt.registerLazySingleton<ShoppingSiteBannerMemory>(
    () => ShoppingSiteBannerMemory(
      hive: getIt.isRegistered<HiveService>() ? getIt<HiveService>() : null,
    ),
  );
  getIt.registerFactory<ShoppingSiteCubit>(
    () => ShoppingSiteCubit(
      getIt<AnalyticsService>(),
      getIt<ShoppingSiteBannerMemory>(),
    ),
  );
  // Carte du bas du site marchand : colis qui attendent leur commande. Rien
  // n'est lu pour un visiteur sans compte.
  getIt.registerFactory<ShoppingSiteCardCubit>(
    () => ShoppingSiteCardCubit(
      getIt<BidRepository>(),
      getIt<AnalyticsService>(),
      hasRealSession: () =>
          getIt.isRegistered<FirebaseSessionProbe>() &&
          getIt<FirebaseSessionProbe>().hasRealSession,
    ),
  );
  // Images des articles de la sélection : un Dio nu (sans jeton ni
  // intercepteur de l'app), borné, fichiers dans le dossier de l'app,
  // `shopping_selection`.
  getIt.registerLazySingleton<ShoppingImageFetcher>(ShoppingImageFetcher.new);
  // Liste d'articles gardée 7 jours sur le téléphone, chiffrée, par compte
  // (jamais pour un visiteur).
  getIt.registerLazySingleton<ShoppingSelectionVault>(
    () => ShoppingSelectionVault(
      storage: SecureFormDraftStorage(),
      currentUid: () {
        final user = FirebaseAuth.instance.currentUser;
        return user == null || user.isAnonymous ? null : user.uid;
      },
      imageDirectory: shoppingSelectionDirectory,
    ),
  );
  // Articles déjà mis dans le panier, cochés pendant la commande d'un colis :
  // gardés 7 jours par colis, chiffrés, par compte.
  getIt.registerLazySingleton<ShoppingCartChecksVault>(
    () => ShoppingCartChecksVault(
      storage: SecureFormDraftStorage(),
      currentUid: () {
        final user = FirebaseAuth.instance.currentUser;
        return user == null || user.isAnonymous ? null : user.uid;
      },
    ),
  );
  getIt.registerFactory<ShoppingCartChecksCubit>(
    () => ShoppingCartChecksCubit(
      getIt<ShoppingCartChecksVault>(),
      getIt<AnalyticsService>(),
    ),
  );
  // Achat arrivé après le départ du voyageur : attendre, ou l'emporter au
  // voyage suivant.
  getIt.registerFactory<ShoppingNextTripCubit>(
    () => ShoppingNextTripCubit(
      getIt<ShoppingRepository>(),
      getIt<AnalyticsService>(),
    ),
  );
  // « Ajouter » du site marchand : sélection de la session
  // (`ShoppingSelectionStore`), images et mesures.
  getIt.registerFactory<ShoppingSelectionCubit>(
    () => ShoppingSelectionCubit(
      getIt<AnalyticsService>(),
      getIt<ShoppingImageFetcher>(),
    ),
  );
  // « Choisir un voyageur » (`/shopping/voyageurs`) : trajets en
  // avion compatibles avec la livraison d'une boutique, pays du lecteur et
  // mesures.
  getIt.registerFactory<ShoppingTripsCubit>(
    () => ShoppingTripsCubit(
      getIt<ShoppingRepository>(),
      getIt<AuthRepository>(),
      getIt<AnalyticsService>(),
    ),
  );
  // Voyageur choisi sur l'accueil Shopping, revérifié au moment de réserver.
  getIt.registerFactory<ShoppingTripCheckCubit>(
    () => ShoppingTripCheckCubit(
      getIt<ShoppingRepository>(),
      getIt<AnalyticsService>(),
    ),
  );
  // Adresse du voyageur, dans la discussion d'un achat réservé.
  getIt.registerFactory<ShoppingAddressCubit>(
    () => ShoppingAddressCubit(getIt<BidRepository>()),
  );
  // Colis d'un achat en ligne en deux onglets : l'onglet ouvert, et les
  // messages non lus de sa conversation.
  getIt.registerFactoryParam<ShoppingParcelTabCubit, ShoppingParcelTab, void>(
    (initial, _) =>
        ShoppingParcelTabCubit(getIt<AnalyticsService>(), initial: initial),
  );
  getIt.registerFactory<ShoppingParcelUnreadCubit>(
    () => ShoppingParcelUnreadCubit(
      getIt<ConversationRepository>(),
      getIt<FirestoreChatRepository>(),
      currentUid: () => FirebaseAuth.instance.currentUser?.uid ?? '',
    ),
  );
  // « Réserver » (`/shopping/proposer`) : demande SANS paiement
  // (négociation), images des articles, mesures.
  getIt.registerFactory<ShoppingProposalCubit>(
    () => ShoppingProposalCubit(
      getIt<BidNegotiationRepository>(),
      getIt<ShoppingRepository>(),
      getIt<AnalyticsService>(),
      images: getIt<ShoppingImageFetcher>(),
    ),
  );
  // « Je reçois des achats en ligne » : option d'un trajet (lecture), sa
  // feuille, et celle du trajet en cours de publication.
  getIt.registerFactory<ShoppingTripOptionCubit>(
    () => ShoppingTripOptionCubit(getIt<ShoppingRepository>()),
  );
  getIt.registerFactory<ShoppingOptionFormCubit>(
    () => ShoppingOptionFormCubit(
      getIt<ShoppingRepository>(),
      getIt<PickupAddressRepository>(),
      getIt<AnalyticsService>(),
    ),
  );
  getIt.registerFactory<ShoppingOptionDraftCubit>(
    () => ShoppingOptionDraftCubit(
      getIt<ShoppingRepository>(),
      getIt<AnalyticsService>(),
    ),
  );
  getIt.registerFactory<ShoppingConsentCubit>(
    () => ShoppingConsentCubit(
      getIt<ShoppingRepository>(),
      analytics: getIt<AnalyticsService>(),
    ),
  );
  getIt.registerFactory<ShoppingOrderCubit>(
    () => ShoppingOrderCubit(
      getIt<ShoppingRepository>(),
      analytics: getIt<AnalyticsService>(),
    ),
  );
  getIt.registerFactory<ShoppingReceptionCubit>(
    () => ShoppingReceptionCubit(
      getIt<ShoppingRepository>(),
      getIt<DonyMediaService>(),
      analytics: getIt<AnalyticsService>(),
    ),
  );
  getIt.registerFactory<StrayArrivalCubit>(
    () => StrayArrivalCubit(
      getIt<ShoppingRepository>(),
      getIt<DonyMediaService>(),
      analytics: getIt<AnalyticsService>(),
    ),
  );
  getIt.registerFactory<BidBloc>(
    () => BidBloc(
      getIt<BidRepository>(),
      getIt<AnalyticsService>(),
      tripBidsEvents: getIt<TripBidsEventsService>(),
    ),
  );

  // Matching — négociation du prix d'un trajet
  getIt.registerLazySingleton<BidNegotiationRemoteDatasource>(
    () => BidNegotiationRemoteDatasource(getIt<ApiClient>()),
  );
  getIt.registerLazySingleton<BidNegotiationRepository>(
    () => BidNegotiationRepository(getIt<BidNegotiationRemoteDatasource>()),
  );
  getIt.registerFactory<BidNegotiationBloc>(
    () => BidNegotiationBloc(
      getIt<BidNegotiationRepository>(),
      getIt<AnalyticsService>(),
      getIt<IConfigRepository>(),
    ),
  );
  getIt.registerFactory<BidPhotosCubit>(
    () => BidPhotosCubit(getIt<BidRepository>(), getIt<AnalyticsService>()),
  );
  getIt.registerFactory<CreateBidWizardCubit>(
    () => CreateBidWizardCubit(getIt<AnalyticsService>()),
  );
  getIt.registerFactoryParam<
    TripWizardCubit,
    ({bool isCompany, bool isGpPro}),
    void
  >(
    (profile, _) => TripWizardCubit(
      getIt<AnalyticsService>(),
      isCompany: profile.isCompany,
      isGpPro: profile.isGpPro,
    ),
  );
  getIt.registerFactory<TripAddressSuggestionsCubit>(
    () => TripAddressSuggestionsCubit(
      getIt<PickupAddressRepository>(),
      getIt<AnnouncementRepository>(),
      getIt<AnalyticsService>(),
    ),
  );
  getIt.registerFactory<TripWizardGridCubit>(
    () => TripWizardGridCubit(getIt<PriceGridRepository>()),
  );
  getIt.registerFactory<TripWizardCompanyTripsCubit>(
    () => TripWizardCompanyTripsCubit(getIt<AnnouncementRepository>()),
  );
  getIt.registerFactory<TripWizardContentCatalogCubit>(
    () => TripWizardContentCatalogCubit(getIt<IContentCategoryRepository>()),
  );
  getIt.registerFactory<ShipmentFilterCubit>(
    () => ShipmentFilterCubit(getIt<AnalyticsService>()),
  );

  // Matching — supplément de prix à la remise
  getIt.registerLazySingleton<BidSupplementRemoteDatasource>(
    () => BidSupplementRemoteDatasource(getIt<ApiClient>()),
  );
  getIt.registerLazySingleton<BidSupplementRepository>(
    () => BidSupplementRepository(getIt<BidSupplementRemoteDatasource>()),
  );

  // Matching — modification d'un colis accepté
  getIt.registerLazySingleton<BidAmendmentRemoteDatasource>(
    () => BidAmendmentRemoteDatasource(getIt<ApiClient>()),
  );
  getIt.registerLazySingleton<BidAmendmentRepository>(
    () => BidAmendmentRepository(getIt<BidAmendmentRemoteDatasource>()),
  );

  // Matching — Mobile Money
  getIt.registerLazySingleton<MobileMoneyRemoteDatasource>(
    () => MobileMoneyRemoteDatasource(getIt<ApiClient>()),
  );
  getIt.registerLazySingleton<MobileMoneyRepository>(
    () => MobileMoneyRepository(getIt<MobileMoneyRemoteDatasource>()),
  );
  getIt.registerFactory<MobileMoneyPaymentBloc>(
    () => MobileMoneyPaymentBloc(
      getIt<MobileMoneyRepository>(),
      getIt<AnalyticsService>(),
    ),
  );

  // Payments — Mobile money (compte de versement)
  getIt.registerLazySingleton<MobileMoneyAccountRemoteDatasource>(
    () => MobileMoneyAccountRemoteDatasource(getIt<ApiClient>()),
  );
  getIt.registerLazySingleton<MobileMoneyAccountRepository>(
    () => MobileMoneyAccountRepository(
      getIt<MobileMoneyAccountRemoteDatasource>(),
    ),
  );
  getIt.registerFactory<MobileMoneyAccountBloc>(
    () => MobileMoneyAccountBloc(
      getIt<MobileMoneyAccountRepository>(),
      getIt<AnalyticsService>(),
    ),
  );

  // Cash commission method
  getIt.registerLazySingleton<CommissionMethodRemoteDatasource>(
    () => CommissionMethodRemoteDatasource(getIt<ApiClient>()),
  );
  getIt.registerLazySingleton<CommissionMethodRepository>(
    () => CommissionMethodRepository(getIt<CommissionMethodRemoteDatasource>()),
  );
  getIt.registerFactory<CommissionMethodBloc>(
    () => CommissionMethodBloc(
      getIt<CommissionMethodRepository>(),
      getIt<AnalyticsService>(),
    ),
  );
  getIt.registerFactory<BidAcceptanceBloc>(
    () => BidAcceptanceBloc(
      getIt<BidRepository>(),
      Stripe.instance,
      getIt<AnalyticsService>(),
      getIt<TripBidsEventsService>(),
    ),
  );
  getIt.registerFactory<BidListFilterCubit>(() => BidListFilterCubit());

  // Payments
  getIt.registerLazySingleton<PaymentRemoteDatasource>(
    () => PaymentRemoteDatasource(getIt<ApiClient>()),
  );
  getIt.registerLazySingleton<PaymentRepository>(
    () => PaymentRepository(getIt<PaymentRemoteDatasource>()),
  );
  getIt.registerFactory<PaymentBloc>(
    () => PaymentBloc(getIt<PaymentRepository>(), getIt<AnalyticsService>()),
  );
  getIt.registerLazySingleton<PaymentGateway>(() => StripePaymentGateway());

  // Mon argent (FLUTTER-HV)
  getIt.registerLazySingleton<MoneyRemoteDatasource>(
    () => MoneyRemoteDatasource(getIt<ApiClient>()),
  );
  getIt.registerLazySingleton<MoneyRepository>(
    () => MoneyRepository(getIt<MoneyRemoteDatasource>()),
  );
  // param1 `true` : pastille d'en-tête ou « Mes trajets » (pas d'événement
  // de consultation). `false` : l'écran « Mon argent ».
  getIt.registerFactoryParam<MoneyOverviewBloc, bool, void>(
    (secondary, _) => MoneyOverviewBloc(
      getIt<MoneyRepository>(),
      getIt<AnalyticsService>(),
      trackViews: !secondary,
    ),
  );
  getIt.registerFactoryParam<MoneyTripsCubit, String?, void>(
    (focusKey, _) =>
        MoneyTripsCubit(getIt<AnalyticsService>(), focusKey: focusKey),
  );

  // Wallet
  getIt.registerLazySingleton<WalletRemoteDatasource>(
    () => WalletRemoteDatasource(getIt<ApiClient>()),
  );
  getIt.registerLazySingleton<WalletRepository>(
    () => WalletRepository(getIt<WalletRemoteDatasource>()),
  );
  getIt.registerFactory<WalletBloc>(
    () => WalletBloc(getIt<WalletRepository>(), getIt<AnalyticsService>()),
  );
  getIt.registerFactory<WalletRefundRequestCubit>(
    () => WalletRefundRequestCubit(
      getIt<WalletRepository>(),
      getIt<AnalyticsService>(),
    ),
  );
  getIt.registerFactory<WalletActiveCurrencyCubit>(
    () => WalletActiveCurrencyCubit(
      getIt<BusinessPrefsRepository>(),
      getIt<AnalyticsService>(),
    ),
  );
  getIt.registerFactory<WalletEligibleTopupsCubit>(
    () => WalletEligibleTopupsCubit(getIt<WalletRepository>()),
  );
  getIt.registerFactory<WalletRefundRequestsListCubit>(
    () => WalletRefundRequestsListCubit(getIt<WalletRepository>()),
  );
  // Dernier compte mobile money payeur, propre à chaque compte.
  getIt.registerLazySingleton<PayerPhoneMemory>(
    () => PayerPhoneMemory(
      storage: SecureFormDraftStorage(),
      currentUid: () => FirebaseAuth.instance.currentUser?.uid,
    ),
  );
  registerPayerAccountDependencies(getIt);
  getIt.registerFactory<WalletTopupMobileMoneyCubit>(
    () => WalletTopupMobileMoneyCubit(
      getIt<WalletRepository>(),
      getIt<AnalyticsService>(),
    ),
  );
  getIt.registerFactory<WalletTopupMobileMoneyAvailabilityCubit>(
    () => WalletTopupMobileMoneyAvailabilityCubit(getIt<WalletRepository>()),
  );
  getIt.registerFactory<WalletTopupCodeCubit>(
    () => WalletTopupCodeCubit(
      getIt<WalletRepository>(),
      analytics: getIt<AnalyticsService>(),
    ),
  );

  // Billing (abonnement PRO)
  getIt.registerLazySingleton<BillingRepository>(
    () => BillingRepository(getIt<ApiClient>()),
  );
  getIt.registerFactory<SubscriptionBloc>(
    () =>
        SubscriptionBloc(getIt<BillingRepository>(), getIt<AnalyticsService>()),
  );

  // Cancellation
  getIt.registerLazySingleton<CancellationRemoteDatasource>(
    () => CancellationRemoteDatasource(getIt<ApiClient>()),
  );
  getIt.registerLazySingleton<CancellationRepository>(
    () => CancellationRepository(getIt<CancellationRemoteDatasource>()),
  );
  getIt.registerFactory<CancellationBloc>(
    () => CancellationBloc(
      getIt<CancellationRepository>(),
      getIt<AnalyticsService>(),
      tripBidsEvents: getIt<TripBidsEventsService>(),
    ),
  );
  getIt.registerFactory<DeliveryNoShowProcedureCubit>(
    () => DeliveryNoShowProcedureCubit(
      getIt<CancellationRepository>(),
      getIt<AnalyticsService>(),
    ),
  );
  // État public des frais d'annulation, gardé pour la session.
  getIt.registerLazySingleton<CancellationFeeConfigCubit>(
    () => CancellationFeeConfigCubit(
      getIt<CancellationRepository>(),
      getIt<AnalyticsService>(),
    ),
  );
  getIt.registerFactory<CancellationFeePreviewCubit>(
    () => CancellationFeePreviewCubit(
      getIt<CancellationRepository>(),
      getIt<AnalyticsService>(),
    ),
  );

  // Magasins, équipe et liens d'invitation d'une société
  getIt.registerLazySingleton<CompanyStoresDatasource>(
    () => CompanyStoresDatasource(getIt<ApiClient>()),
  );
  getIt.registerLazySingleton<CompanyStoresRepository>(
    () => CompanyStoresRepository(getIt<CompanyStoresDatasource>()),
  );
  getIt.registerFactory<StoresBloc>(
    () =>
        StoresBloc(getIt<CompanyStoresRepository>(), getIt<AnalyticsService>()),
  );
  // Formulaire d'un magasin : `storeId` nul = création ; `initial` = magasin
  // déjà lu par la liste ; `defaultCountry` = pays proposé avant l'adresse.
  getIt.registerFactoryParam<
    StoreFormCubit,
    ({String? storeId, StoreModel? initial}),
    String
  >(
    (args, defaultCountry) => StoreFormCubit(
      getIt<CompanyStoresRepository>(),
      getIt<AnalyticsService>(),
      storeId: args.storeId,
      initial: args.initial,
      defaultCountry: defaultCountry,
    ),
  );

  // Équipe d'une société : liste, activités d'un membre (param : linkId),
  // feuille d'invitation (param : magasins actifs de la société).
  getIt.registerFactory<TeamBloc>(
    () => TeamBloc(getIt<CompanyStoresRepository>(), getIt<AnalyticsService>()),
  );
  getIt.registerFactoryParam<MemberActivityBloc, String, void>(
    (linkId, _) => MemberActivityBloc(
      getIt<CompanyStoresRepository>(),
      getIt<AnalyticsService>(),
      linkId,
    ),
  );
  getIt.registerFactoryParam<InviteLinksCubit, List<StoreModel>, void>(
    (stores, _) => InviteLinksCubit(
      getIt<CompanyStoresRepository>(),
      getIt<AnalyticsService>(),
      stores: stores,
    ),
  );
  // Invitation à rejoindre une équipe : jeton d'un lien gardé 7 jours
  // (jamais journalisé), aperçu et acceptation du lien, invitations par
  // pseudo reçues (bannière de Moi).
  getIt.registerLazySingleton<PendingInviteTokenStore>(
    PendingInviteTokenStore.new,
  );
  getIt.registerFactory<InviteAcceptCubit>(
    () => InviteAcceptCubit(
      getIt<CompanyStoresRepository>(),
      getIt<PendingInviteTokenStore>(),
      getIt<AnalyticsService>(),
    ),
  );
  getIt.registerFactory<CompanyInvitationsCubit>(
    () => CompanyInvitationsCubit(
      getIt<CompanyStoresRepository>(),
      getIt<AnalyticsService>(),
    ),
  );
  // Travail d'un membre d'équipe : appartenances (bloc « Je travaille
  // pour » d'Activités, onglet Suivi d'un magasinier) et « Colis du
  // magasin » (param : magasin et onglet).
  getIt.registerLazySingleton<StoreWorkDatasource>(
    () => StoreWorkDatasource(getIt<ApiClient>()),
  );
  getIt.registerLazySingleton<StoreWorkRepository>(
    () => StoreWorkRepository(
      getIt<StoreWorkDatasource>(),
      getIt<CompanyStoresRepository>(),
    ),
  );
  // Colis hors Yadony : suivi voyageur et rattachement expéditeur ou
  // destinataire.
  getIt.registerLazySingleton<ExternalParcelDatasource>(
    () => ExternalParcelDatasource(getIt<ApiClient>()),
  );
  getIt.registerLazySingleton<ExternalParcelRepository>(
    () => ExternalParcelRepository(getIt<ExternalParcelDatasource>()),
  );
  getIt.registerFactory<TripExternalParcelsCubit>(
    () => TripExternalParcelsCubit(
      getIt<ExternalParcelRepository>(),
      getIt<AnalyticsService>(),
    ),
  );
  // Colis hors Yadony rattachés au compte, pour Mes colis : un cubit par
  // ouverture de l'écran.
  getIt.registerFactory<MyExternalParcelsCubit>(
    () => MyExternalParcelsCubit(
      getIt<ExternalParcelRepository>(),
      getIt<AnalyticsService>(),
    ),
  );
  // Jeton d'un lien de suivi de colis hors Yadony (`/c/{jeton}`) : gardé le
  // temps de se connecter, consommé une fois par Suivi, jamais journalisé.
  getIt.registerLazySingleton<PendingExternalClaimStore>(
    PendingExternalClaimStore.new,
  );
  // Rattachement d'un colis hors Yadony au compte (numéro saisi dans Suivi,
  // ou lien de suivi) : un cubit par ouverture de l'écran Suivi.
  getIt.registerFactory<ExternalParcelClaimCubit>(
    () => ExternalParcelClaimCubit(
      getIt<ExternalParcelRepository>(),
      getIt<AnalyticsService>(),
      getIt<EnvoisRefreshNotifier>(),
    ),
  );
  // Formulaire « Nouveau colis » : un cubit par ouverture de l'écran, pour le
  // trajet et le pays d'indicatif donnés.
  getIt.registerFactoryParam<
    ExternalParcelFormCubit,
    ExternalParcelFormArgs,
    void
  >(
    (args, _) => ExternalParcelFormCubit(
      getIt<ExternalParcelRepository>(),
      getIt<DonyMediaService>(),
      getIt<AnalyticsService>(),
      announcementId: args.announcementId,
      defaultCountry: args.defaultCountry,
    ),
  );
  // Feuille de partage (« Prévenir ») : un cubit par ouverture, pour le colis
  // donné.
  getIt.registerFactoryParam<
    ExternalParcelShareCubit,
    ExternalParcelShareArgs,
    void
  >(
    (args, _) => ExternalParcelShareCubit(
      getIt<ExternalParcelRepository>(),
      getIt<AnalyticsService>(),
      parcelId: args.parcelId,
      arrival: args.arrival,
    ),
  );
  getIt.registerFactory<MembershipsCubit>(
    () => MembershipsCubit(
      getIt<StoreWorkRepository>(),
      getIt<AnalyticsService>(),
    ),
  );
  getIt.registerFactoryParam<StoreParcelsBloc, StoreParcelsArgs, void>(
    (args, _) => StoreParcelsBloc(
      getIt<StoreWorkRepository>(),
      getIt<AnalyticsService>(),
      args.storeId,
      initialTab: args.initialTab,
    ),
  );
  // Passages au guichet (colis reçu, remise au voyageur, arrivée) dans
  // l'onglet Suivi du magasin (param : magasin).
  getIt.registerFactoryParam<StoreScanCubit, String, void>(
    (storeId, _) => StoreScanCubit(
      getIt<StoreWorkRepository>(),
      getIt<TrackingRepository>(),
      getIt<AnalyticsService>(),
      storeId,
    ),
  );
  // Voyageur d'équipe : « Mes trajets à faire » et « Mon trajet » (param :
  // trajet). La file hors ligne est lue au premier geste, pas ici.
  getIt.registerFactory<CarrierTripsCubit>(
    () => CarrierTripsCubit(
      getIt<StoreWorkRepository>(),
      getIt<AnalyticsService>(),
    ),
  );
  getIt.registerFactoryParam<CarrierTripDetailCubit, String, CarrierTripModel?>(
    (announcementId, trip) => CarrierTripDetailCubit(
      getIt<StoreWorkRepository>(),
      getIt<OfflineSyncService>(),
      getIt<AnalyticsService>(),
      announcementId,
      trip: trip,
    ),
  );
  // Livraison au destinataire au magasin (passage 4) et problème au guichet.
  getIt.registerFactoryParam<StoreDeliveryCubit, StoreDeliveryArgs, void>(
    (args, _) => StoreDeliveryCubit(
      getIt<TrackingRepository>(),
      getIt<AnalyticsService>(),
      args,
    ),
  );
  getIt.registerFactoryParam<ParcelIssueCubit, ParcelIssueArgs, void>(
    (args, _) => ParcelIssueCubit(
      getIt<TrackingRepository>(),
      getIt<IncidentReportRemoteDatasource>(),
      getIt<DonyMediaService>(),
      getIt<AnalyticsService>(),
      args,
    ),
  );
  // Trajet de société : « Mes magasins » dans les feuilles d'adresse et
  // « Voyageur du trajet » (création et « Gérer mon trajet »).
  getIt.registerFactory<TripStoresCubit>(
    () => TripStoresCubit(
      getIt<CompanyStoresRepository>(),
      getIt<AnalyticsService>(),
    ),
  );
  getIt.registerFactoryParam<CarrierPickerCubit, CarrierPickerArgs, void>(
    (args, _) => CarrierPickerCubit(
      getIt<CompanyStoresRepository>(),
      getIt<AnalyticsService>(),
      announcementId: args.announcementId,
      initialCarrier: args.carrier,
    ),
  );

  // GP Pro (badge accordé par l'admin après une demande)
  getIt.registerLazySingleton<GpProRemoteDatasource>(
    () => GpProRemoteDatasource(getIt<ApiClient>()),
  );
  getIt.registerLazySingleton<GpProRepository>(
    () => GpProRepository(getIt<GpProRemoteDatasource>()),
  );
  getIt.registerFactory<GpProCubit>(
    () => GpProCubit(getIt(), getIt<AnalyticsService>()),
  );

  // Informations fiscales (déclaration DAC7 : jamais bloquante)
  getIt.registerLazySingleton<TaxInfoRemoteDatasource>(
    () => TaxInfoRemoteDatasource(getIt<ApiClient>()),
  );
  getIt.registerLazySingleton<TaxInfoRepository>(
    () => TaxInfoRepository(getIt<TaxInfoRemoteDatasource>()),
  );
  getIt.registerLazySingleton<TaxInfoSession>(TaxInfoSession.new);
  getIt.registerFactory<TaxInfoCubit>(
    () => TaxInfoCubit(getIt<TaxInfoRepository>(), getIt<AnalyticsService>()),
  );
  getIt.registerFactoryParam<TaxInfoPromptCubit, String, void>(
    (userId, _) => TaxInfoPromptCubit(
      getIt<TaxInfoRepository>(),
      getIt<AnalyticsService>(),
      getIt<TaxInfoSession>(),
      userId,
    ),
  );

  // Statut légal du voyageur (particulier / professionnel)
  getIt.registerLazySingleton<TravelerStatusRemoteDatasource>(
    () => TravelerStatusRemoteDatasource(getIt<ApiClient>()),
  );
  getIt.registerLazySingleton<TravelerStatusRepository>(
    () => TravelerStatusRepository(getIt<TravelerStatusRemoteDatasource>()),
  );
  getIt.registerFactory<TravelerStatusCubit>(
    () => TravelerStatusCubit(
      getIt<TravelerStatusRepository>(),
      getIt<AnalyticsService>(),
    ),
  );

  // Signalement d'incident
  getIt.registerLazySingleton<IncidentReportRemoteDatasource>(
    () => IncidentReportRemoteDatasource(getIt<ApiClient>()),
  );
  getIt.registerLazySingleton<IncidentReportRepository>(
    () => IncidentReportRepository(getIt<IncidentReportRemoteDatasource>()),
  );
  // Rapports du scarabée vers le backend (admin › Signalements), en plus de
  // Sentry. Résolu à la demande par DonyFeedbackButton.
  getIt.registerLazySingleton<ScreenFeedbackSender>(
    () => ScreenFeedbackSender(getIt<IncidentReportRepository>()),
  );
  getIt.registerFactory<IncidentReportCubit>(
    () => IncidentReportCubit(
      getIt<IncidentReportRepository>(),
      getIt<AnalyticsService>(),
    ),
  );
  getIt.registerFactory<IncidentPhotosCubit>(
    () => IncidentPhotosCubit(
      getIt<IncidentReportRepository>(),
      getIt<AnalyticsService>(),
    ),
  );

  // Messaging
  getIt.registerLazySingleton<ConversationRepository>(
    () => ConversationRepository(getIt<ApiClient>()),
  );
  // Présence (« En ligne », « Actif il y a 12 min ») : le signal vit avec
  // l'app, la lecture avec l'écran qui l'affiche.
  getIt.registerLazySingleton<PresenceRepository>(
    () => PresenceRepository(getIt<ApiClient>()),
  );
  getIt.registerLazySingleton<PresenceSignalService>(
    () => PresenceSignalService(getIt<PresenceRepository>()),
    dispose: (s) => s.dispose(),
  );
  getIt.registerFactoryParam<ConversationPresenceCubit, String?, void>(
    (conversationId, _) => ConversationPresenceCubit(
      getIt<PresenceRepository>(),
      conversationId: conversationId,
    ),
  );
  // Photos du chat en mémoire (FLUTTER-B4), partagées par les bulles et la
  // visionneuse.
  getIt.registerLazySingleton<ChatImageCache>(
    () => ChatImageCache(getIt<ConversationRepository>()),
  );
  // Messages vocaux (YADO-2249) : octets en mémoire, téléchargés au tap sur
  // lecture ; un lecteur et un enregistreur par écran de chat.
  getIt.registerLazySingleton<ChatVoiceCache>(
    () => ChatVoiceCache(getIt<ConversationRepository>()),
  );
  getIt.registerFactory<VoiceRecorderCubit>(
    () => VoiceRecorderCubit(
      RecordVoiceRecorderService(),
      getIt<AnalyticsService>(),
    ),
  );
  getIt.registerFactory<VoicePlaybackCubit>(
    () => VoicePlaybackCubit(
      AudioplayersVoicePlayer(),
      getIt<ChatVoiceCache>(),
      getIt<AnalyticsService>(),
    ),
  );
  getIt.registerLazySingleton<FirestoreChatRepository>(
    () => FirestoreChatRepository(FirebaseFirestore.instance),
  );
  getIt.registerLazySingleton<ConversationListBloc>(
    () => ConversationListBloc(
      getIt<ConversationRepository>(),
      getIt<FirestoreChatRepository>(),
      blockEvents: getIt<BlockEventsService>(),
      newMessages: getIt<NotificationService>().newMessageStream,
      analytics: getIt<AnalyticsService>(),
    ),
    dispose: (b) => b.close(),
  );
  // Sélection multiple (FLUTTER-M4) : une instance par écran (liste, archives).
  getIt.registerFactoryParam<
    ConversationSelectionCubit,
    ConversationSelectionSource,
    void
  >(
    (source, _) => ConversationSelectionCubit(
      analytics: getIt<AnalyticsService>(),
      source: source,
    ),
  );
  // Brouillons de messages par conversation (FLUTTER-CY), dans user_prefs
  // pour être vidés avec le reste à la déconnexion.
  getIt.registerLazySingleton<ChatDraftStore>(
    () => ChatDraftStore(getIt<HiveService>().userPrefs),
  );
  // Modification / suppression de ses messages (FLUTTER-MG) : callables
  // dony-functions. Région par défaut (us-central1), comme onNewMessage.
  getIt.registerLazySingleton<MessageEditRepository>(
    () => MessageEditRepository(FirebaseFunctions.instance),
  );
  getIt.registerFactory<ChatBloc>(
    () => ChatBloc(
      getIt<FirestoreChatRepository>(),
      getIt<ConversationRepository>(),
      getIt<AnalyticsService>(),
      editRepository: getIt<MessageEditRepository>(),
    ),
  );
  getIt.registerFactoryParam<
    ConversationNotificationsCubit,
    ConversationModel,
    void
  >(
    (conversation, _) => ConversationNotificationsCubit(
      getIt<ConversationRepository>(),
      getIt<AnalyticsService>(),
      conversation: conversation,
    ),
  );
  getIt.registerFactory<ConversationOpenBloc>(
    () => ConversationOpenBloc(
      getIt<ConversationRepository>(),
      getIt<AnalyticsService>(),
    ),
  );
  // Tuile « Poser une question » de la feuille d'un trajet : une instance
  // par tuile. Session lue au moment de l'appui, comme la feuille.
  getIt.registerFactory<AskQuestionCubit>(
    () => AskQuestionCubit(
      getIt<ConversationRepository>(),
      getIt<AnalyticsService>(),
      hasRealSession: () =>
          getIt.isRegistered<FirebaseSessionProbe>() &&
          getIt<FirebaseSessionProbe>().hasRealSession,
    ),
  );
  // Révélation du numéro au tap sur « appeler » (le numéro n'est plus dans les DTO).
  getIt.registerFactory<ContactRevealBloc>(
    () => ContactRevealBloc(getIt<BidRepository>()),
  );

  // Config (commission rate)
  // Mode maintenance : singleton global, écouté par MaintenanceGate (app.dart)
  // et démarré dans main.dart.
  getIt.registerLazySingleton<MaintenanceRepository>(
    () => MaintenanceRepository(
      MaintenanceRemoteDatasource(getIt<ApiClient>()),
      MaintenanceLiveDatasource(FirebaseFirestore.instance),
    ),
  );
  getIt.registerLazySingleton<MaintenanceCubit>(
    () => MaintenanceCubit(
      getIt<MaintenanceRepository>(),
      getIt<MaintenanceSignal>(),
      getIt<AnalyticsService>(),
    ),
    dispose: (c) => c.close(),
  );

  // Modals vidéo : un état par session (un modal au plus par lancement),
  // lu par le shell (VideoModalHost) et par les boutons de publication
  // (VideoModalGate).
  getIt.registerLazySingleton<VideoModalRepository>(
    () => VideoModalRepository(
      VideoModalRemoteDatasource(getIt<ApiClient>()),
      VideoModalLocalDatasource(),
    ),
  );
  getIt.registerLazySingleton<VideoModalBloc>(
    () => VideoModalBloc(
      getIt<VideoModalRepository>(),
      getIt<AnalyticsService>(),
      hasRealSession: () => getIt<FirebaseSessionProbe>().hasRealSession,
    ),
    dispose: (b) => b.close(),
  );

  getIt.registerLazySingleton<ConfigDatasource>(
    () => ConfigDatasource(getIt<ApiClient>()),
  );
  getIt.registerLazySingleton<IConfigRepository>(
    () => ConfigRepository(getIt<ConfigDatasource>()),
  );

  // Connect onboarding
  getIt.registerLazySingleton<ConnectOnboardingDatasource>(
    () => ConnectOnboardingDatasource(getIt<ApiClient>()),
  );
  getIt.registerLazySingleton<IConnectOnboardingRepository>(
    () => ConnectOnboardingRepository(getIt<ConnectOnboardingDatasource>()),
  );
  getIt.registerFactory<BankAccountLinkCubit>(
    () => BankAccountLinkCubit(
      getIt<IConnectOnboardingRepository>(),
      getIt<AnalyticsService>(),
    ),
  );
  getIt.registerFactory<ConnectOnboardingBloc>(
    () => ConnectOnboardingBloc(
      getIt<IConnectOnboardingRepository>(),
      analytics: getIt<AnalyticsService>(),
    ),
  );

  // Content categories (catalogue unifié des types de contenu de colis)
  getIt.registerLazySingleton<ContentCategoryDatasource>(
    () => ContentCategoryDatasource(getIt<ApiClient>()),
  );
  getIt.registerLazySingleton<IContentCategoryRepository>(
    () => ContentCategoryRepository(getIt<ContentCategoryDatasource>()),
  );

  // Profile (upgrade PRO + statistiques PRO)
  getIt.registerLazySingleton<ProfileRepository>(
    () => ProfileRepository(getIt<ApiClient>()),
  );
  getIt.registerFactory<UsernameCubit>(
    () => UsernameCubit(getIt<ProfileRepository>(), getIt<AnalyticsService>()),
  );
  getIt.registerFactory<UpgradeToProBloc>(
    () =>
        UpgradeToProBloc(getIt<ProfileRepository>(), getIt<AnalyticsService>()),
  );
  getIt.registerFactory<FaqBloc>(() => FaqBloc(getIt<AnalyticsService>()));
  getIt.registerLazySingleton<HelpCenterConfigSource>(
    () => HelpCenterRemoteConfigDatasource(),
  );
  getIt.registerLazySingleton<HelpCenterRepository>(
    () => HelpCenterRepository(getIt<HelpCenterConfigSource>()),
  );
  getIt.registerFactory<HelpCenterBloc>(
    () => HelpCenterBloc(
      getIt<HelpCenterRepository>(),
      getIt<AnalyticsService>(),
    ),
  );

  // Support (tickets utilisateur ↔ admin)
  getIt.registerLazySingleton<SupportRepository>(
    () => SupportRepository(getIt<ApiClient>()),
  );
  getIt.registerLazySingleton<SupportLiveEvents>(
    SupportLiveEvents.new,
    dispose: (e) => e.dispose(),
  );
  getIt.registerFactory<SupportBloc>(
    () => SupportBloc(
      getIt<SupportRepository>(),
      getIt<AnalyticsService>(),
      incomingMessages: getIt<SupportLiveEvents>().messages,
    ),
  );
  getIt.registerFactory<SupportContactCubit>(
    () => SupportContactCubit(
      getIt<IConfigRepository>(),
      getIt<AnalyticsService>(),
    ),
  );
  // Singletons : le badge de l'onglet, la ligne épinglée et l'écran de détail
  // partagent la même instance pour que la pastille s'éteigne à la lecture.
  // Le résumé alimente à la fois l'aperçu et le compteur de non-lus.
  getIt.registerLazySingleton<SupportSummaryCubit>(
    () => SupportSummaryCubit(getIt<SupportRepository>()),
  );
  getIt.registerLazySingleton<SupportUnreadCubit>(
    () => SupportUnreadCubit(
      getIt<SupportRepository>(),
      summaryCubit: getIt<SupportSummaryCubit>(),
    ),
  );

  // Assistant IA (dépôt REST, pas de cache ni de temps réel)
  getIt.registerLazySingleton<AssistantRepository>(
    () => AssistantRepository(getIt<ApiClient>()),
  );
  // Singleton : la conversation survit à la fermeture de l'écran (en mémoire
  // seulement, perdue au redémarrage de l'app).
  getIt.registerLazySingleton<AssistantBloc>(
    () => AssistantBloc(
      getIt<AssistantRepository>(),
      getIt<SupportRepository>(),
      getIt<AnalyticsService>(),
    ),
  );
  // Dictée de l'écran de l'assistant : une instance par écran. Le
  // SpeechService (singleton) est enregistré avec les formulaires IA.
  getIt.registerFactory<AssistantVoiceCubit>(
    () => AssistantVoiceCubit(getIt<SpeechService>()),
  );

  // Formulaires remplis par l'IA (trajet, demande d'envoi)
  registerAiFormDraftDependencies(getIt);

  // Settings — Account Deletion
  getIt.registerLazySingleton<AccountDeletionRepository>(
    () => AccountDeletionRepository(getIt<ApiClient>()),
  );
  getIt.registerFactory<AccountDeletionBloc>(
    () => AccountDeletionBloc(
      getIt<AccountDeletionRepository>(),
      getIt<AnalyticsService>(),
      getIt<AppleTokenRevoker>(),
    ),
  );

  // Settings — Data Export (RGPD)
  getIt.registerFactory<DataExportBloc>(
    () => DataExportBloc(getIt<ApiClient>()),
  );

  // Settings — App Preferences (theme, language, SMS, destinations)
  getIt.registerLazySingleton<AppPreferencesBloc>(
    () => AppPreferencesBloc(getIt<HiveService>().userPrefs),
  );
  // Billets d'avion affichés ou masqués dans Activités : singleton, le hub et
  // les Paramètres lisent le même état et le hub suit la bascule sans
  // redémarrage.
  getIt.registerLazySingleton<FlightsVisibilityCubit>(
    () => FlightsVisibilityCubit(
      getIt<HiveService>().userPrefs,
      getIt<AnalyticsService>(),
    ),
  );
  // Au masquage des billets, propose de mettre les alertes prix en pause.
  getIt.registerFactory<FlightAlertsPauseCubit>(
    () => FlightAlertsPauseCubit(
      getIt<FlightsRepository>(),
      getIt<AnalyticsService>(),
      updates: getIt<FlightAlertUpdates>(),
    ),
  );

  // Settings — Privacy (contactKycOnly + hidePhoneNumber via backend)
  getIt.registerLazySingleton<PrivacySettingsDatasource>(
    () => PrivacySettingsDatasource(getIt<ApiClient>()),
  );
  getIt.registerLazySingleton<PrivacySettingsRepository>(
    () => PrivacySettingsRepository(getIt<PrivacySettingsDatasource>()),
  );
  getIt.registerFactory<PrivacySettingsBloc>(
    () => PrivacySettingsBloc(
      getIt<PrivacySettingsRepository>(),
      getIt<HiveService>().userPrefs,
      getIt<AnalyticsService>(),
    ),
  );
  // Singleton : c'est le canal par lequel les écrans déjà ouverts apprennent
  // qu'un blocage vient d'avoir lieu ailleurs dans l'application.
  getIt.registerLazySingleton<BlockEventsService>(() => BlockEventsService());
  // Singleton : trajet marqué arrivé depuis un écran, relu par le hub Scan &
  // Suivi et le détail d'un colis déjà ouverts (FLUTTER-D6).
  getIt.registerLazySingleton<TripArrivalEventsService>(
    TripArrivalEventsService.new,
  );
  // Singleton : demande acceptée ou refusée, colis annulé, relus par l'écran
  // du trajet resté sous l'écran où la réponse a été donnée.
  getIt.registerLazySingleton<TripBidsEventsService>(TripBidsEventsService.new);
  getIt.registerLazySingleton<BlockedUsersDatasource>(
    () => BlockedUsersDatasource(getIt<ApiClient>()),
  );
  getIt.registerLazySingleton<BlockedUsersRepository>(
    () => BlockedUsersRepository(getIt<BlockedUsersDatasource>()),
  );
  getIt.registerFactory<BlockedUsersBloc>(
    () => BlockedUsersBloc(
      getIt<BlockedUsersRepository>(),
      getIt<AnalyticsService>(),
      getIt<BlockEventsService>(),
    ),
  );

  // Settings — Notification preferences
  getIt.registerLazySingleton<NotificationPrefsRemoteDatasource>(
    () => NotificationPrefsRemoteDatasource(getIt<ApiClient>()),
  );
  getIt.registerLazySingleton<NotificationPrefsRepository>(
    () =>
        NotificationPrefsRepository(getIt<NotificationPrefsRemoteDatasource>()),
  );
  getIt.registerFactory<NotificationPrefsBloc>(
    () => NotificationPrefsBloc(
      getIt<HiveService>().userPrefs,
      getIt<PackageRequestRepository>(),
      getIt<AnalyticsService>(),
      getIt<NotificationPrefsRepository>(),
    ),
  );

  // Settings — Business preferences (Hive + API sync)
  getIt.registerLazySingleton<BusinessPrefsRemoteDatasource>(
    () => BusinessPrefsRemoteDatasource(getIt<ApiClient>()),
  );
  getIt.registerLazySingleton<BusinessPrefsRepository>(
    () => BusinessPrefsRepository(getIt<BusinessPrefsRemoteDatasource>()),
  );

  // Settings — langue du compte (envoyée au serveur, source de vérité entre
  // clients : voir `AcceptLanguageInterceptor` pour l'en-tête HTTP).
  getIt.registerLazySingleton<UserLanguageRemoteDatasource>(
    () => UserLanguageRemoteDatasource(getIt<ApiClient>()),
  );
  getIt.registerLazySingleton<UserLanguageRepository>(
    () => UserLanguageRepository(getIt<UserLanguageRemoteDatasource>()),
  );
  getIt.registerFactory<LanguageSyncCubit>(
    () => LanguageSyncCubit(
      getIt<UserLanguageRepository>(),
      getIt<AnalyticsService>(),
    ),
  );
  getIt.registerLazySingleton<BusinessPrefsBloc>(
    () => BusinessPrefsBloc(
      getIt<BusinessPrefsRepository>(),
      getIt<HiveService>().userPrefs,
      analytics: getIt<AnalyticsService>(),
    ),
    dispose: (b) => b.close(),
  );

  // Settings — Accessibility.
  // Singleton et non factory : l'état pilote le thème et le MediaQuery de
  // toute l'application depuis app.dart. Une factory donnerait une instance
  // distincte à l'écran de réglages, et aucun changement ne sortirait de cet
  // écran, ce qui était précisément le bug corrigé ici.
  getIt.registerLazySingleton<AccessibilityBloc>(
    () => AccessibilityBloc(
      getIt<HiveService>().userPrefs,
      getIt<AnalyticsService>(),
    ),
  );

  // Settings — Diagnostics (version app + ping API)
  getIt.registerFactory<DiagnosticsBloc>(
    () => DiagnosticsBloc(getIt<ApiClient>()),
  );

  // Settings — Connected Devices
  getIt.registerLazySingleton<ConnectedDevicesDatasource>(
    () => ConnectedDevicesDatasource(getIt<ApiClient>()),
  );
  getIt.registerLazySingleton<ConnectedDevicesRepository>(
    () => ConnectedDevicesRepository(getIt<ConnectedDevicesDatasource>()),
  );
  getIt.registerFactory<ConnectedDevicesBloc>(
    () => ConnectedDevicesBloc(getIt<ConnectedDevicesRepository>()),
  );

  // Ratings
  getIt.registerLazySingleton<RatingRepository>(
    () => RatingRepository(getIt<ApiClient>()),
  );
  getIt.registerLazySingleton<RatingQueueRepository>(
    () => RatingQueueRepository(getIt<ApiClient>()),
  );
  getIt.registerLazySingleton<RatingEntryResolver>(
    () => RatingEntryResolver(getIt<RatingQueueRepository>()),
  );
  // Boutons « Noter » : verrou par colis pendant la lecture de la file.
  getIt.registerLazySingleton<RatingEntryCubit>(
    () => RatingEntryCubit(getIt<RatingEntryResolver>()),
    dispose: (c) => c.close(),
  );
  // Feuille « N avis à donner » du shell : au plus une par 24 h, horodatage
  // dans user_prefs (vidé à la déconnexion).
  getIt.registerLazySingleton<RatingSheetThrottle>(
    () => RatingSheetThrottle(getIt<HiveService>().userPrefs),
  );
  getIt.registerFactory<DeliveryRatingCubit>(
    () => DeliveryRatingCubit(
      getIt<BidRepository>(),
      getIt<RatingEntryResolver>(),
    ),
  );
  getIt.registerFactory<RatingPromptCubit>(
    () => RatingPromptCubit(
      getIt<RatingQueueRepository>(),
      getIt<RatingSheetThrottle>(),
    ),
  );
  // Singleton : une note envoyée depuis n'importe quelle instance de
  // RatingBloc (invite racine, détail d'un colis, scan) rafraîchit le détail
  // du colis déjà ouvert (FLUTTER-HQ).
  getIt.registerLazySingleton<RatingEventsService>(RatingEventsService.new);
  getIt.registerLazySingleton<RatingPromptTracker>(
    () => RatingPromptTracker(getIt<HiveService>().userPrefs),
  );
  getIt.registerLazySingleton<StoreReviewService>(
    () => StoreReviewService(
      getIt<HiveService>().userPrefs,
      getIt<AnalyticsService>(),
    ),
  );
  getIt.registerFactory<RatingBloc>(
    () => RatingBloc(
      getIt<RatingRepository>(),
      getIt<AnalyticsService>(),
      ratingEvents: getIt<RatingEventsService>(),
      promptTracker: getIt<RatingPromptTracker>(),
      storeReview: getIt<StoreReviewService>(),
    ),
  );
  getIt.registerFactory<RatingQueueBloc>(
    () => RatingQueueBloc(
      getIt<RatingQueueRepository>(),
      getIt<AnalyticsService>(),
      storeReview: getIt<StoreReviewService>(),
      ratingEvents: getIt<RatingEventsService>(),
    ),
  );
  getIt.registerLazySingleton<MyReviewsBloc>(
    () => MyReviewsBloc(getIt<RatingRepository>(), getIt<AnalyticsService>()),
    dispose: (b) => b.close(),
  );
  getIt.registerFactory<ProfilePublicBloc>(
    () => ProfilePublicBloc(
      getIt<ProfileRepository>(),
      getIt<RatingRepository>(),
    ),
  );
  getIt.registerLazySingleton<VitrineRepository>(
    () => VitrineRepository(getIt<ApiClient>()),
  );
  getIt.registerFactory<MyVitrineCubit>(
    () => MyVitrineCubit(getIt<VitrineRepository>(), getIt<AnalyticsService>()),
  );
  getIt.registerFactory<GpProShowcaseCubit>(
    () => GpProShowcaseCubit(
      getIt<PriceGridRepository>(),
      getIt<AnalyticsService>(),
    ),
  );
  getIt.registerFactory<OpenListingsCubit>(
    () => OpenListingsCubit(
      getIt<ProfileRepository>(),
      getIt<AnalyticsService>(),
    ),
  );
  getIt.registerFactory<RequestSenderCubit>(
    () => RequestSenderCubit(
      getIt<ProfileRepository>(),
      getIt<AnalyticsService>(),
    ),
  );
  getIt.registerFactory<UserReviewsCubit>(
    () =>
        UserReviewsCubit(getIt<RatingRepository>(), getIt<AnalyticsService>()),
  );

  // Tracking
  getIt.registerLazySingleton<TrackingRepository>(
    () => TrackingRepository(getIt<ApiClient>()),
  );
  // Déclarations de remise et de livraison (yadony-back #809).
  getIt.registerLazySingleton<HandoverDeclarationRepository>(
    () => HandoverDeclarationRepository(
      getIt<ApiClient>(),
      getIt<TrackingRepository>(),
    ),
  );
  // Fenêtre des confirmations : une seule instance, lue par l'app (garde,
  // fiche du colis, conversation).
  getIt.registerLazySingleton<PendingConfirmationBloc>(
    () => PendingConfirmationBloc(
      getIt<HandoverDeclarationRepository>(),
      getIt<DonyMediaService>(),
      getIt<AnalyticsService>(),
      getIt<ExternalParcelRepository>(),
      foregroundPushes: getIt<NotificationService>().foregroundPushStream,
    ),
  );
  // Déclarations depuis la fiche du colis et la conversation.
  getIt.registerFactory<ParcelDeclarationCubit>(
    () => ParcelDeclarationCubit(
      getIt<HandoverDeclarationRepository>(),
      getIt<DonyMediaService>(),
      getIt<PendingConfirmationBloc>(),
      getIt<AnalyticsService>(),
    ),
  );
  getIt.registerLazySingleton<TripTrackingRepository>(
    () => TripTrackingRepository(getIt<ApiClient>()),
  );
  // Consentement au partage de l'avancée du trajet : une seule instance, son
  // état est lu par l'app et les réglages.
  getIt.registerLazySingleton<TrackingConsentCubit>(
    () => TrackingConsentCubit(
      box: () => getIt<HiveService>().userPrefs,
      locator: const ScanLocator(),
      analytics: getIt<AnalyticsService>(),
      showSheet: TrackingConsentSheet.show,
    ),
  );
  // « Je pars » : un cubit par écran de trajet (paramètre : id du trajet).
  getIt.registerFactoryParam<TripDepartCubit, String, void>(
    (announcementId, _) => TripDepartCubit(
      announcementId: announcementId,
      tracking: getIt<TripTrackingRepository>(),
      locator: const ScanLocator(),
      consent: getIt<TrackingConsentCubit>(),
      analytics: getIt<AnalyticsService>(),
      box: () => getIt<HiveService>().userPrefs,
    ),
  );
  // Mesure de la carte « Suivi du voyageur » : une instance par carte.
  getIt.registerFactory<TravelerTrackingCardCubit>(
    () => TravelerTrackingCardCubit(analytics: getIt<AnalyticsService>()),
  );
  // Cycle de vie de l'app (reprise, démarrage à froid) : une seule instance.
  getIt.registerLazySingleton<PositionReporterCubit>(
    () => PositionReporterCubit(
      announcements: getIt<AnnouncementRepository>(),
      tracking: getIt<TripTrackingRepository>(),
      locator: const ScanLocator(),
      analytics: getIt<AnalyticsService>(),
      hasRealSession: () {
        final user = FirebaseAuth.instance.currentUser;
        return user != null && !user.isAnonymous;
      },
      sharingGranted: () => getIt<TrackingConsentCubit>().sharingGranted,
    ),
  );
  getIt.registerLazySingleton<OfflineSyncService>(
    () => OfflineSyncService(
      getIt<HiveService>(),
      getIt<TrackingRepository>(),
      getIt<ErrorReportingService>(),
      DateTime.now,
      null,
      TrackingQueuePhotoStore(),
      getIt<AnalyticsService>(),
    ),
    dispose: (s) => s.dispose(),
  );
  getIt.registerFactory<TrackingBloc>(
    () => TrackingBloc(
      getIt<TrackingRepository>(),
      getIt<OfflineSyncService>(),
      getIt<AnalyticsService>(),
    ),
  );
  getIt.registerFactory<PickupCodeRequestCubit>(
    () => PickupCodeRequestCubit(
      getIt<TrackingRepository>(),
      getIt<AnalyticsService>(),
    ),
  );
  getIt.registerFactory<SuiviCubit>(
    () => SuiviCubit(
      getIt<BidRepository>(),
      getIt<TrackingRepository>(),
      getIt<AnalyticsService>(),
    ),
  );
  getIt.registerFactory<SuiviValidationCubit>(
    () => SuiviValidationCubit(
      getIt<OfflineSyncService>(),
      const ScanLocator(),
      getIt<AnalyticsService>(),
    ),
  );
  getIt.registerFactory<ScanHubCubit>(
    () => ScanHubCubit(
      getIt<AnnouncementRepository>(),
      getIt<BidRepository>(),
      getIt<AnalyticsService>(),
      getIt<TrackingRepository>(),
      tripArrivalEvents: getIt<TripArrivalEventsService>(),
    ),
  );

  // City autocomplete
  getIt.registerLazySingleton<CityDatasource>(
    () => CityDatasource(dio: getIt<ApiClient>().dio),
  );
  // Recherche d'une personne par son nom (yadony-back #831), écran de
  // recherche du nouvel accueil.
  getIt.registerLazySingleton<PeopleSearchRepository>(
    () => PeopleSearchRepository(getIt<ApiClient>().dio),
  );
  getIt.registerLazySingleton<CityRepository>(
    () => CityRepository(datasource: getIt<CityDatasource>()),
  );
  getIt.registerFactory<CitySearchBloc>(
    () => CitySearchBloc(getIt<CityRepository>()),
  );
  getIt.registerLazySingleton<RecentCityStore>(
    () => RecentCityStore(getIt<HiveService>()),
  );

  // Address book — Pickup Addresses
  getIt.registerLazySingleton<PickupAddressDatasource>(
    () => PickupAddressDatasource(getIt<ApiClient>()),
  );
  getIt.registerLazySingleton<PickupAddressRepository>(
    () => PickupAddressRepository(getIt<PickupAddressDatasource>()),
  );
  getIt.registerFactory<PickupAddressBloc>(
    () => PickupAddressBloc(getIt<PickupAddressRepository>()),
  );

  // Address book — Delivery Addresses
  getIt.registerLazySingleton<DeliveryAddressDatasource>(
    () => DeliveryAddressDatasource(getIt<ApiClient>()),
  );
  getIt.registerLazySingleton<DeliveryAddressRepository>(
    () => DeliveryAddressRepository(getIt<DeliveryAddressDatasource>()),
  );
  getIt.registerFactory<DeliveryAddressBloc>(
    () => DeliveryAddressBloc(getIt<DeliveryAddressRepository>()),
  );

  // Trip templates — modèles de trajet réutilisables
  getIt.registerLazySingleton<TripTemplateDatasource>(
    () => TripTemplateDatasource(getIt<ApiClient>()),
  );
  getIt.registerLazySingleton<TripTemplateRepository>(
    () => TripTemplateRepository(getIt<TripTemplateDatasource>()),
  );
  getIt.registerFactory<TripTemplateBloc>(
    () => TripTemplateBloc(
      getIt<TripTemplateRepository>(),
      analytics: getIt<AnalyticsService>(),
    ),
  );
  getIt.registerLazySingleton<TripRecurrenceDatasource>(
    () => TripRecurrenceDatasource(getIt<ApiClient>()),
  );
  getIt.registerLazySingleton<TripRecurrenceRepository>(
    () => TripRecurrenceRepository(getIt<TripRecurrenceDatasource>()),
  );
  getIt.registerFactory<TripRecurrenceBloc>(
    () => TripRecurrenceBloc(
      getIt<TripRecurrenceRepository>(),
      analytics: getIt<AnalyticsService>(),
    ),
  );

  // Address book — Recipients
  getIt.registerLazySingleton<RecipientDatasource>(
    () => RecipientDatasource(getIt<ApiClient>()),
  );
  getIt.registerLazySingleton<RecipientRepository>(
    () => RecipientRepository(getIt<RecipientDatasource>()),
  );
  getIt.registerFactory<RecipientBloc>(
    () =>
        RecipientBloc(getIt<RecipientRepository>(), getIt<AnalyticsService>()),
  );

  // Appels audio in-app (Stream Video) : jeton et lancement contrôlés par le back.
  getIt.registerLazySingleton<CallsDatasource>(
    () => CallsDatasource(getIt<ApiClient>()),
  );
  getIt.registerLazySingleton<CallsRepository>(
    () => CallsRepository(getIt<CallsDatasource>()),
  );
  getIt.registerLazySingleton<CallGateway>(
    () => StreamCallGateway(tokenRetry: getIt<FcmTokenRetry>()),
  );
  foregroundStreamVideoPushHandler = (data) =>
      getIt<CallGateway>().handlePush(data);
  getIt.registerLazySingleton<CallSessionService>(
    () => CallSessionService(getIt<CallsRepository>(), getIt<CallGateway>()),
  );
  getIt.registerFactory<CallBloc>(
    () => CallBloc(
      getIt<CallsRepository>(),
      getIt<CallGateway>(),
      getIt<AnalyticsService>(),
      ringback: AudioPlayersRingbackTone(),
    ),
  );
  // Appel en cours tenu hors de son écran (réduire, barre d'appel : FLUTTER-DG).
  getIt.registerLazySingleton<ActiveCallHolder>(
    () => ActiveCallHolder(() => getIt<CallBloc>()),
  );
  // Appels Yadony sur l'écran verrouillé (FLUTTER-92).
  getIt.registerLazySingleton<CallLockScreenService>(CallLockScreenService.new);
  getIt.registerFactory<CallLockScreenCubit>(
    () => CallLockScreenCubit(
      getIt<CallLockScreenService>(),
      getIt<HiveService>(),
      getIt<AnalyticsService>(),
    ),
  );

  // Destinataire Yadony par invitation (lot 4)
  getIt.registerLazySingleton<RecipientInvitationDatasource>(
    () => RecipientInvitationDatasource(getIt<ApiClient>()),
  );
  getIt.registerLazySingleton<RecipientInvitationRepository>(
    () => RecipientInvitationRepository(getIt<RecipientInvitationDatasource>()),
  );
  getIt.registerFactory<InviteRecipientCubit>(
    () => InviteRecipientCubit(
      getIt<RecipientInvitationRepository>(),
      getIt<AnalyticsService>(),
    ),
  );
  getIt.registerFactory<DesignateYadonyUserCubit>(
    () => DesignateYadonyUserCubit(
      getIt<RecipientInvitationRepository>(),
      getIt<AnalyticsService>(),
    ),
  );
  getIt.registerFactory<SentInvitationsCubit>(
    () => SentInvitationsCubit(
      getIt<RecipientInvitationRepository>(),
      getIt<AnalyticsService>(),
    ),
  );
  getIt.registerFactory<IncomingInvitationsCubit>(
    () => IncomingInvitationsCubit(
      getIt<RecipientInvitationRepository>(),
      getIt<AnalyticsService>(),
    ),
  );

  // Subscriptions (abonnements voyageurs)
  getIt.registerLazySingleton<SubscriptionsRepository>(
    () => SubscriptionsRemoteDatasource(getIt<ApiClient>()),
  );
  getIt.registerFactory<SubscriptionsBloc>(
    () => SubscriptionsBloc(
      getIt<SubscriptionsRepository>(),
      getIt<AnalyticsService>(),
      blockEvents: getIt<BlockEventsService>(),
    ),
  );
  getIt.registerFactory<TravelerSubscribeBloc>(
    () => TravelerSubscribeBloc(getIt<SubscriptionsRepository>()),
  );

  // Referral
  getIt.registerLazySingleton<ReferralDatasource>(
    () => ReferralDatasource(getIt<ApiClient>()),
  );
  getIt.registerLazySingleton<ReferralRepository>(
    () => ReferralRepository(getIt<ReferralDatasource>()),
  );
  getIt.registerLazySingleton<ReferralBloc>(
    () => ReferralBloc(getIt<ReferralRepository>(), getIt<AnalyticsService>()),
    dispose: (b) => b.close(),
  );
  // Code parrain venu d'un lien d'invitation, en attente de l'inscription.
  getIt.registerLazySingleton<PendingReferralCodeStore>(
    PendingReferralCodeStore.new,
  );
  getIt.registerLazySingleton<PendingReferralRedeemer>(
    () => PendingReferralRedeemer(
      getIt<PendingReferralCodeStore>(),
      getIt<ReferralRepository>(),
      getIt<AnalyticsService>(),
    ),
  );

  registerRewardsDependencies(getIt);

  // Package request marketplace
  getIt.registerLazySingleton<PackageRequestRepository>(
    () => PackageRequestRepository(
      getIt<ApiClient>(),
      gridLoader: (id) => getIt<IConfigRepository>().getCommissionGridById(id),
    ),
  );
  // Corridor alerts (alertes corridor voyageur)
  getIt.registerLazySingleton<CorridorAlertRepository>(
    () => CorridorAlertRepository(getIt<ApiClient>()),
  );
  // Route habituelle proposée sur l'accueil
  getIt.registerLazySingleton<HomeRouteRepository>(
    () => HomeRouteRepository(
      recents: SearchRecentsStore(getIt<HiveService>().userPrefs),
      requests: getIt<PackageRequestRepository>(),
      alerts: getIt<CorridorAlertRepository>(),
      announcements: getIt<AnnouncementRepository>(),
      now: DateTime.now,
    ),
  );
  getIt.registerFactory<HomeRouteCubit>(
    () => HomeRouteCubit(
      routes: getIt<HomeRouteRepository>(),
      announcements: getIt<AnnouncementRepository>(),
      requests: getIt<PackageRequestRepository>(),
      flags: getIt<FeatureFlagsService>(),
    ),
  );
  getIt.registerFactory<CorridorAlertListBloc>(
    () => CorridorAlertListBloc(
      getIt<CorridorAlertRepository>(),
      getIt<AnalyticsService>(),
    ),
  );
  // param1 = record {editing, direction, prefill} — direction forcée par rôle
  // ou from editing ; prefill = création préremplie (dupliquer, recherche).
  getIt.registerFactoryParam<
    CorridorAlertFormCubit,
    ({
      CorridorAlertModel? editing,
      AlertDirection direction,
      CorridorAlertDraft? prefill,
    }),
    void
  >(
    (params, _) => CorridorAlertFormCubit(
      getIt<CorridorAlertRepository>(),
      getIt<AnalyticsService>(),
      editing: params.editing,
      initialDirection: params.direction,
      prefill: params.prefill,
    ),
  );
  // param1 = alertId (String), param2 = alerte déjà connue (null depuis un
  // push : le cubit la charge par son id).
  getIt.registerFactoryParam<
    CorridorAlertMatchesCubit,
    String,
    CorridorAlertModel?
  >(
    (alertId, alert) => CorridorAlertMatchesCubit(
      getIt<CorridorAlertRepository>(),
      getIt<AnalyticsService>(),
      alertId: alertId,
      alert: alert,
    ),
  );
  // Billets d'avion en affiliation (onglet Billets, alertes prix).
  getIt.registerLazySingleton<FlightsRemoteDatasource>(
    () => FlightsRemoteDatasource(getIt<ApiClient>()),
  );
  getIt.registerLazySingleton<FlightsRepository>(
    () => FlightsRepository(getIt<FlightsRemoteDatasource>()),
  );
  getIt.registerLazySingleton<FlightRecentStore>(
    () => HiveFlightRecentStore(getIt<HiveService>()),
  );
  getIt.registerLazySingleton<FlightLocator>(() => const GeoFlightLocator());
  getIt.registerFactory<FlightSearchCubit>(
    () => FlightSearchCubit(
      getIt<FlightsRepository>(),
      getIt<AnalyticsService>(),
      recents: getIt<FlightRecentStore>(),
    ),
  );
  getIt.registerFactory<FlightDealsCubit>(
    () => FlightDealsCubit(getIt<FlightsRepository>()),
  );
  getIt.registerFactory<FlightPlacesCubit>(
    () => FlightPlacesCubit(
      getIt<FlightsRepository>(),
      recents: getIt<FlightRecentStore>(),
      locator: getIt<FlightLocator>(),
      analytics: getIt<AnalyticsService>(),
    ),
  );
  getIt.registerFactoryParam<
    FlightRoutePickerCubit,
    FlightRoutePickerArgs,
    void
  >((args, _) => FlightRoutePickerCubit(args));
  getIt.registerLazySingleton<FlightAlertUpdates>(FlightAlertUpdates.new);
  getIt.registerFactory<FlightAlertsCubit>(
    () => FlightAlertsCubit(
      getIt<FlightsRepository>(),
      getIt<AnalyticsService>(),
      updates: getIt<FlightAlertUpdates>(),
    ),
  );
  getIt.registerFactoryParam<
    FlightAlertOffersCubit,
    FlightAlertOffersArgs,
    void
  >(
    (args, _) => FlightAlertOffersCubit(
      getIt<FlightsRepository>(),
      getIt<AnalyticsService>(),
      alertId: args.alertId,
      alert: args.alert,
      source: args.source,
    ),
  );
  getIt.registerFactory<FlightLinkCubit>(
    () => FlightLinkCubit(
      getIt<FlightsRepository>(),
      getIt<AnalyticsService>(),
      getIt<ExternalUrlLauncher>(),
    ),
  );
  // « Me prévenir si de la place se libère » sur un trajet complet (FLUTTER-JH).
  getIt.registerLazySingleton<TripSpaceAlertRepository>(
    () => TripSpaceAlertRepository(getIt<ApiClient>()),
  );
  // param1 = announcementId.
  getIt.registerFactoryParam<TripSpaceAlertCubit, String, void>(
    (announcementId, _) => TripSpaceAlertCubit(
      getIt<TripSpaceAlertRepository>(),
      getIt<AnalyticsService>(),
      announcementId: announcementId,
    ),
  );
  // Résumé des nouveautés pour la tuile « Mes alertes » du hub Activités.
  getIt.registerFactory<CorridorAlertSummaryCubit>(
    () => CorridorAlertSummaryCubit(getIt<CorridorAlertRepository>()),
  );
  getIt.registerLazySingleton<NegotiationRepository>(
    () => NegotiationRepository(
      getIt<ApiClient>(),
      gridLoader: (id) => getIt<IConfigRepository>().getCommissionGridById(id),
    ),
  );
  getIt.registerLazySingleton<PriceEstimationRepository>(
    () => PriceEstimationRepository(getIt<ApiClient>()),
  );
  // param1 = demande à éditer (null → mode création).
  // param2 = source de duplication (dupliquer, republier ; null sinon).
  getIt.registerFactoryParam<
    PackageRequestFormBloc,
    PackageRequest?,
    PackageRequestDuplicate?
  >(
    (editing, duplicating) => PackageRequestFormBloc(
      getIt<PackageRequestRepository>(),
      analytics: getIt<AnalyticsService>(),
      editing: editing,
      duplicating: duplicating,
    ),
  );
  // param1 = id de la demande à afficher (écran et sheet « Ma demande »).
  getIt.registerFactoryParam<PackageRequestDetailCubit, String, void>(
    (requestId, _) => PackageRequestDetailCubit(
      getIt<PackageRequestRepository>(),
      getIt<AnnouncementRepository>(),
      getIt<BidRepository>(),
      getIt<AnalyticsService>(),
      requestId: requestId,
    ),
  );
  getIt.registerFactory<PackageRequestSearchBloc>(
    () => PackageRequestSearchBloc(
      getIt<PackageRequestRepository>(),
      getIt<AnalyticsService>(),
    ),
  );
  getIt.registerFactory<PackageRequestPhotosCubit>(
    () => PackageRequestPhotosCubit(
      getIt<PackageRequestRepository>(),
      getIt<AnalyticsService>(),
    ),
  );
  getIt.registerLazySingleton<PackageRequestBloc>(
    () => PackageRequestBloc(getIt<PackageRequestRepository>()),
    dispose: (b) => b.close(),
  );
  getIt.registerFactory<NegotiationBloc>(
    () => NegotiationBloc(
      getIt<NegotiationRepository>(),
      analytics: getIt<AnalyticsService>(),
      stripe: Stripe.instance,
    ),
  );
  // Singleton comme son homologue des demandes : l'écran « Discussions de
  // prix » le fournit par `BlocProvider.value`, et son compteur alimente des
  // pastilles hors de cet écran.
  getIt.registerLazySingleton<BidNegotiationListBloc>(
    () => BidNegotiationListBloc(getIt<BidNegotiationRepository>()),
  );
  getIt.registerLazySingleton<NegotiationListBloc>(
    () => NegotiationListBloc(getIt<NegotiationRepository>()),
    dispose: (b) => b.close(),
  );
  getIt.registerFactory<CompleteDetailsBloc>(
    () => CompleteDetailsBloc(getIt<PackageRequestRepository>()),
  );
  getIt.registerFactory<RequestFilterCubit>(() => RequestFilterCubit());
  getIt.registerFactory<NegotiationFilterCubit>(() => NegotiationFilterCubit());

  // Stripe account status (global singleton)
  getIt.registerLazySingleton<StripeAccountDatasource>(
    () => StripeAccountDatasource(getIt<ApiClient>()),
  );
  getIt.registerLazySingleton<IStripeAccountRepository>(
    () => StripeAccountRepository(getIt<StripeAccountDatasource>()),
  );
  getIt.registerLazySingleton<StripeAccountBloc>(
    () => StripeAccountBloc(getIt<IStripeAccountRepository>()),
    dispose: (b) => b.close(),
  );

  // Favorites
  getIt.registerLazySingleton<FavoriteRemoteDatasource>(
    () => FavoriteRemoteDatasource(getIt<ApiClient>()),
  );
  getIt.registerLazySingleton<FavoriteRepository>(
    () => FavoriteRepository(getIt<FavoriteRemoteDatasource>()),
  );
  getIt.registerLazySingleton<FavoritesMigration>(
    () => FavoritesMigration(getIt<HiveService>(), getIt<FavoriteRepository>()),
  );
  // Global singleton — shared source-of-truth for heart buttons across the app
  getIt.registerLazySingleton<FavoriteIdsCubit>(
    () => FavoriteIdsCubit(getIt<FavoriteRepository>()),
    dispose: (c) => c.close(),
  );
  // J'aime des trajets — singleton partagé par toutes les cartes
  getIt.registerLazySingleton<TripLikeRemoteDatasource>(
    () => TripLikeRemoteDatasource(getIt<ApiClient>()),
  );
  getIt.registerLazySingleton<TripLikeRepository>(
    () => TripLikeRepository(getIt<TripLikeRemoteDatasource>()),
  );
  getIt.registerLazySingleton<TripLikesCubit>(
    () =>
        TripLikesCubit(getIt<TripLikeRepository>(), getIt<AnalyticsService>()),
    dispose: (c) => c.close(),
  );
  getIt.registerFactory<FavoriteTripsCubit>(
    () => FavoriteTripsCubit(getIt<FavoriteRepository>()),
  );
  getIt.registerFactory<FavoriteRequestsCubit>(
    () => FavoriteRequestsCubit(getIt<FavoriteRepository>()),
  );

  // Disputes
  getIt.registerLazySingleton<DisputeRemoteDatasource>(
    () => DisputeRemoteDatasource(getIt<ApiClient>()),
  );
  getIt.registerLazySingleton<DisputeRepository>(
    () => DisputeRepository(getIt<DisputeRemoteDatasource>()),
  );
  getIt.registerFactory<DisputeListBloc>(
    () =>
        DisputeListBloc(getIt<DisputeRepository>(), getIt<AnalyticsService>()),
  );

  // Verrou de version minimale (min_supported_build, Firebase Remote Config)
  getIt.registerLazySingleton<AppUpdateConfigSource>(
    () => AppUpdateRemoteConfigDatasource(
      intervalRemote: ApiRemoteConfigIntervalRemote(getIt<ApiClient>()),
    ),
  );
  getIt.registerLazySingleton<AppUpdateService>(
    () => AppUpdateService(getIt<AppUpdateConfigSource>()),
  );
  getIt.registerLazySingleton<AppUpdateSnoozeStore>(
    PrefsAppUpdateSnoozeStore.new,
  );
  getIt.registerFactory<AppUpdatePromptCubit>(
    () => AppUpdatePromptCubit(
      getIt<AppUpdateService>(),
      getIt<AppUpdateSnoozeStore>(),
      getIt<AnalyticsService>(),
    ),
  );
}
