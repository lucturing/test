# == Schema Information
#
# Table name: email_logs
#
#  id           :bigint           not null, primary key
#  email        :string
#  mailer       :string
#  mailer_class :string
#  created_at   :datetime         not null
#  updated_at   :datetime         not null
#  user_id      :integer
#
# Indexes
#
#  index_email_logs_on_user_id  (user_id)
#
require 'rails_helper'

RSpec.describe EmailLog, type: :model do
  pending "add some examples to (or delete) #{__FILE__}"
end
