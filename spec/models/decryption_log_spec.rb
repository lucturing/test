# == Schema Information
#
# Table name: decryption_logs
#
#  id             :bigint           not null, primary key
#  decrypter_type :string           not null
#  field          :string           not null
#  notes          :string
#  result         :string
#  source_type    :string           not null
#  created_at     :datetime         not null
#  updated_at     :datetime         not null
#  decrypter_id   :integer          not null
#  source_id      :integer          not null
#
# Indexes
#
#  index_decryption_logs_on_decrypter_type_and_decrypter_id  (decrypter_type,decrypter_id)
#  index_decryption_logs_on_field                            (field)
#  index_decryption_logs_on_result                           (result)
#  index_decryption_logs_on_source_id_and_source_type        (source_id,source_type)
#

require 'rails_helper'

RSpec.describe DecryptionLog, type: :model do
  pending "add some examples to (or delete) #{__FILE__}"
end
