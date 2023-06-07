# == Schema Information
#
# Table name: deferred_transfers
#
#  id                   :bigint           not null, primary key
#  amount_in_cents      :integer          not null
#  creator_type         :string           not null
#  error_message        :string
#  expired_at           :datetime
#  from_type            :string           not null
#  processed_at         :datetime
#  resolved_object_type :string
#  status               :string           default("pending"), not null
#  trigger              :string           not null
#  trigger_object_type  :string           not null
#  created_at           :datetime         not null
#  updated_at           :datetime         not null
#  creator_id           :integer          not null
#  from_id              :integer          not null
#  resolved_object_id   :integer
#  trigger_object_id    :integer          not null
#
# Indexes
#
#  deferred_resolved_object                           (resolved_object_type,resolved_object_id)
#  deferred_trigger_obj                               (trigger_object_id,trigger_object_type)
#  index_deferred_transfers_on_from_id_and_from_type  (from_id,from_type)
#
FactoryBot.define do
  factory :deferred_transfer do
    from { create(:account) }
    amount_in_cents { 1 }
    trigger_object { create(:user) }
    trigger { 'personal_account_open' }
    status { 'pending' }
    creator { create(:user) }
  end
end
