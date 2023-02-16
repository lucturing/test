module Types
  class ReferralLinkType < BaseObject
    field :id, ID, null: true
    field :team_id, ID, null: true
    field :share_url, String, null: true
    field :referrer_payout_in_cents, Integer, null: true
    field :max_payout_in_cents,
          Integer,
          null: true,
          method: :max_referrer_payout_in_cents
  end
end
