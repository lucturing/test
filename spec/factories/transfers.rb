# == Schema Information
#
# Table name: transfers
#
<<<<<<< HEAD
#  id                       :bigint           not null, primary key
#  amount_in_cents          :integer          not null
#  canceled_at              :datetime
#  canceled_by_user         :boolean          default(FALSE)
#  completion_estimate      :date
#  context                  :string           default("transfer"), not null
#  counterparty_notified_at :datetime
#  creator_type             :string           not null
#  effective_date           :date
#  error_message            :string
#  from_type                :string           not null
#  idempotency_key          :string           not null
#  notes                    :text
#  process_at               :datetime
#  process_now              :boolean          default(FALSE), not null
#  process_on               :date
#  processed_at             :datetime
#  service                  :string           not null
#  status                   :string           default("hold"), not null
#  to_type                  :string           not null
#  tp_error                 :string
#  transaction_appeared_at  :datetime
#  created_at               :datetime         not null
#  updated_at               :datetime         not null
#  account_id               :integer
#  creator_id               :integer          not null
#  from_id                  :integer          not null
#  recurring_transfer_id    :integer
#  to_id                    :integer          not null
#  tp_id                    :string
=======
#  id                              :bigint           not null, primary key
#  amount_in_cents                 :integer          not null
#  canceled_at                     :datetime
#  canceled_by_user                :boolean          default(FALSE)
#  completion_estimate             :date
#  context                         :string           default("transfer"), not null
#  counterparty_notified_at        :datetime
#  creator_type                    :string           not null
#  effective_date                  :date
#  error_message                   :string
#  from_type                       :string           not null
#  idempotency_key                 :string           not null
#  notes                           :text
#  process_at                      :datetime
#  process_now                     :boolean          default(FALSE), not null
#  process_on                      :date
#  processed_at                    :datetime
#  provider                        :string           not null
#  service                         :string           not null
#  source_ownership_overrider_type :string
#  status                          :string           default("hold"), not null
#  to_type                         :string           not null
#  tp_error                        :string
#  transaction_appeared_at         :datetime
#  created_at                      :datetime         not null
#  updated_at                      :datetime         not null
#  account_id                      :integer
#  creator_id                      :integer          not null
#  from_id                         :integer          not null
#  recurring_transfer_id           :integer
#  source_ownership_overrider_id   :integer
#  to_id                           :integer          not null
#  tp_id                           :string
>>>>>>> 572f0011719072d7020586153f1a53a2b2f9bbf9
#
# Indexes
#
#  index_transfers_on_account_id                   (account_id)
#  index_transfers_on_canceled_at                  (canceled_at)
#  index_transfers_on_context                      (context)
#  index_transfers_on_counterparty_notified_at     (counterparty_notified_at)
#  index_transfers_on_creator_id_and_creator_type  (creator_id,creator_type)
#  index_transfers_on_from_id_and_from_type        (from_id,from_type)
#  index_transfers_on_idempotency_key              (idempotency_key) UNIQUE
#  index_transfers_on_process_at                   (process_at)
#  index_transfers_on_process_on                   (process_on)
#  index_transfers_on_processed_at                 (processed_at)
#  index_transfers_on_recurring_transfer_id        (recurring_transfer_id)
#  index_transfers_on_status                       (status)
#  index_transfers_on_to_id_and_to_type            (to_id,to_type)
#  index_transfers_on_tp_id                        (tp_id)
#  index_transfers_on_transaction_appeared_at      (transaction_appeared_at)
#

FactoryBot.define do
  factory :transfer do
    service { Transfer::DEFAULT_SEC_CODE }
    status { 'hold' }
    process_on { 1.day.from_now }
  end
end
