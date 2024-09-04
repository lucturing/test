# == Schema Information
#
# Table name: cards
#
#  id                        :bigint           not null, primary key
#  activated_at              :datetime
#  admin_frozen              :boolean          default(FALSE), not null
#  admin_frozen_at           :datetime
#  bank_client               :string           default("miser"), not null
#  cards_plus                :boolean          default(FALSE)
#  demo                      :boolean          default(FALSE), not null
#  expiration                :string
#  first_transaction_at      :datetime
#  fulfillment_status        :string
#  last_four                 :string           not null
#  last_transaction_at       :datetime
#  locked_by_account_at      :datetime
#  modality                  :string           default("physical"), not null
#  name                      :string
#  pin_is_set                :boolean          default(FALSE), not null
#  position                  :integer
#  replacement_requested_at  :datetime
#  shipped_on                :date
#  status                    :string           default("unactivated"), not null
#  template                  :string           default("standard"), not null
#  terminate_after_first_use :boolean          default(FALSE), not null
#  terminated_at             :datetime
#  termination_reason        :string
#  update_initial_limit_at   :datetime
#  updated_initial_limit_at  :datetime
#  created_at                :datetime         not null
#  updated_at                :datetime         not null
#  account_id                :integer          not null
#  card_product_id           :integer
#  companion_id              :integer
#  internal_counterparty_id  :bigint
#  tp_id                     :string           not null
#  user_id                   :integer          not null
#
# Indexes
#
#  index_cards_on_account_id           (account_id)
#  index_cards_on_activated_at         (activated_at)
#  index_cards_on_admin_frozen         (admin_frozen)
#  index_cards_on_card_product_id      (card_product_id)
#  index_cards_on_companion_id         (companion_id)
#  index_cards_on_demo                 (demo)
#  index_cards_on_last_transaction_at  (last_transaction_at)
#  index_cards_on_modality             (modality)
#  index_cards_on_status               (status)
#  index_cards_on_tp_id                (tp_id) UNIQUE
#  index_cards_on_user_id              (user_id)
#  limit_timestamps                    (update_initial_limit_at,updated_initial_limit_at)
#

FactoryBot.define do
  factory :card do
    association(:card_product)
    sequence :last_four do |n|
      "#{n}#{n}#{n}#{n}"
    end
    skip_auto_activate { true }

    account { create(:account) }
    sequence :tp_id
    bank_client { 'fbo' }
    expiration { 1.year.from_now.strftime('%m%y') }
    name { 'Test Card' }

    after(:build) { |c| c.user ||= c.account.users.first }

    trait :physical do
      modality { CardProduct::PHYSICAL_KEY }
      transient { daily_limit { 0 } }
      after(:create) do |c, e|
        c.reload
        if e.daily_limit
          c.limit_restrictions.update_all(amount_in_cents: e.daily_limit)
        end
      end
    end

    trait :virtual do
      modality { CardProduct::VIRTUAL_KEY }
      transient { daily_limit { 0 } }
      after(:create) do |c, e|
        c.reload
        if e.daily_limit
          c.limit_restrictions.update_all(amount_in_cents: e.daily_limit)
        end
      end
    end

    trait :with_astra_counterparty do
      internal_counterparty { create(:counterparty, :astra) }
    end

    trait :activated do
      activated_at { Time.current }
      status { 'active' }
    end

    trait :single_use do
      template { 'single_use' }
      terminate_after_first_use { true }
    end
  end
end
