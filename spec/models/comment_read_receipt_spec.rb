# == Schema Information
#
# Table name: comment_read_receipts
#
#  id         :bigint           not null, primary key
#  read_at    :datetime         not null
#  created_at :datetime         not null
#  updated_at :datetime         not null
#  comment_id :integer          not null
#  user_id    :integer          not null
#
# Indexes
#
#  index_comment_read_receipts_on_comment_id  (comment_id)
#  index_comment_read_receipts_on_user_id     (user_id)
#

require 'rails_helper'

RSpec.describe CommentReadReceipt, type: :model do
  pending "add some examples to (or delete) #{__FILE__}"
end
