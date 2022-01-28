module Types
  class AdminReferralLinkType < BaseObject
    field :id, ID, null: true
    field :deactivated_at, GraphQL::Types::ISO8601DateTime, null: true
    field :flag_level, String, null: true
    field :flagged_at, GraphQL::Types::ISO8601DateTime, null: true
    field :owner_type, String, null: true
    field :share_url, String, null: true
    field :slug, String, null: true
    field :created_at, GraphQL::Types::ISO8601DateTime, null: true
    field :updated_at, GraphQL::Types::ISO8601DateTime, null: true
    field :referrer_payout_in_cents, Integer, null: true
    field :max_payout_in_cents,
          Integer,
          null: true,
          method: :max_referrer_payout_in_cents
    field :referral_logs, [Types::AdminReferralLogType], null: true
    field :owner_id, ID, null: true
    field :referal_offer, Types::AdminReferralOfferType, null: true
    def referral_offer
      ReferralOffer.where(id: @object.referral_offer_id)
    end
  end
end
