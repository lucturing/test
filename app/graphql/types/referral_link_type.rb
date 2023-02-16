module Types
  class ReferralLinkType < BaseObject
    field :id, ID, null: true
    field :card_background_color, String, null: true
    field :card_cta_copy, String, null: true
    field :card_description, String, null: true
    field :card_image_url, String, null: true
    field :card_text_color, String, null: true
    field :card_title, String, null: true
    field :code, String, null: true
    field :max_payout_in_cents,
          Integer,
          null: true,
          method: :max_referrer_payout_in_cents
    field :referrer_payout_in_cents, Integer, null: true
    field :share_url, String, null: true
    field :team_id, ID, null: true
  end
end
