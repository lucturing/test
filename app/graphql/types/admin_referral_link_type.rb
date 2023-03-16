module Types
  class AdminReferralLinkType < BaseObject
    field :id, ID, null: true
    field :admin_note, String, null: true
    field :card_background_color, String, null: true
    field :card_cta_copy, String, null: true
    field :card_description, String, null: true
    field :card_image_url, String, null: true
    field :card_text_color, String, null: true
    field :card_title, String, null: true
    field :code, String, null: true
    field :created_at, GraphQL::Types::ISO8601DateTime, null: true
    field :deactivated_at, GraphQL::Types::ISO8601DateTime, null: true
    field :consumed_at, GraphQL::Types::ISO8601DateTime, null: true
    field :flag_level, String, null: true
    field :flagged_at, GraphQL::Types::ISO8601DateTime, null: true
    field :last_snoozed_at, GraphQL::Types::ISO8601DateTime, null: true
    field :max_payout_in_cents,
          Integer,
          null: true,
          method: :max_referrer_payout_in_cents
    field :owner_id, ID, null: true
    field :owner_type, String, null: true
    field :previously_flagged_at, GraphQL::Types::ISO8601DateTime, null: true
    field :referral_logs, [Types::AdminReferralLogType], null: true
    field :referral_offer, Types::AdminReferralOfferType, null: true
    field :referrer_payout_in_cents, Integer, null: true
    field :share_url, String, null: true
    field :slug, String, null: true
    field :snooze_until, GraphQL::Types::ISO8601DateTime, null: true
    field :updated_at, GraphQL::Types::ISO8601DateTime, null: true
  end
end
