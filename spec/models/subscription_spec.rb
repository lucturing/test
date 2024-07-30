# == Schema Information
#
# Table name: subscriptions
#
#  id                          :bigint           not null, primary key
#  amount_in_cents             :integer
#  cancelation_code            :string
#  canceled_at                 :datetime
#  canceler_type               :string
#  deactivate_features_on      :date
#  deactivated_features_at     :datetime
#  first_billing_date          :date
#  force_billed_at             :datetime
#  free_trial_ends_on          :date
#  original_first_billing_date :date
#  original_free_trial_ends_on :date
#  status                      :string
#  subscriber_type             :string
#  created_at                  :datetime         not null
#  updated_at                  :datetime         not null
#  billing_account_id          :integer
#  canceler_id                 :integer
#  creator_id                  :integer
#  force_billed_by_user_id     :integer
#  subscriber_id               :integer
#  subscription_plan_id        :integer          not null
#
# Indexes
#
#  index_subscriptions_on_billing_account_id                 (billing_account_id)
#  index_subscriptions_on_status                             (status)
#  index_subscriptions_on_subscriber_type_and_subscriber_id  (subscriber_type,subscriber_id)
#
require 'rails_helper'

RSpec.describe Subscription, type: :model do
  pending "add some examples to (or delete) #{__FILE__}"
end
