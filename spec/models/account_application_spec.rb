# == Schema Information
#
# Table name: account_applications
#
#  id                                :bigint           not null, primary key
#  account_type                      :string           default("joint"), not null
#  application_type                  :string           default("standard"), not null
#  archived_at                       :datetime
#  automatically_issue_cards         :boolean          default(FALSE), not null
#  bank_client                       :string           default("miser"), not null
#  cx_notified_at                    :datetime
#  demo                              :boolean          default(FALSE), not null
#  deprecated_person_application_ids :text             default([]), not null, is an Array
#  deprecated_user_ids               :text             is an Array
#  final_decisioned_at               :datetime
#  idempotency_key                   :string           not null
#  kyc_model                         :string           default("tp_alloy"), not null
#  manual_review_mailers_sent_at     :datetime
#  new_team_name                     :string
#  original_status                   :string
#  product                           :string           not null
#  send_manual_review_reminders_on   :date
#  skip_notifications                :boolean          default(FALSE)
#  status                            :string           default("pending"), not null
#  created_at                        :datetime         not null
#  updated_at                        :datetime         not null
#  account_id                        :integer
#  archiver_id                       :integer
#  new_household_id                  :integer
#  team_id                           :integer
#  tp_id                             :string
#
# Indexes
#
#  index_account_applications_on_account_id                         (account_id)
#  index_account_applications_on_archived_at                        (archived_at)
#  index_account_applications_on_demo                               (demo)
#  index_account_applications_on_deprecated_person_application_ids  (deprecated_person_application_ids) USING gin
#  index_account_applications_on_deprecated_user_ids                (deprecated_user_ids) USING gin
#  index_account_applications_on_idempotency_key                    (idempotency_key) UNIQUE
#  index_account_applications_on_original_status                    (original_status)
#  index_account_applications_on_product                            (product)
#  index_account_applications_on_send_manual_review_reminders_on    (send_manual_review_reminders_on)
#  index_account_applications_on_status                             (status)
#

require 'rails_helper'

RSpec.describe AccountApplication, type: :model do
  pending "add some examples to (or delete) #{__FILE__}"
end
