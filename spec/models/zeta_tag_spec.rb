# == Schema Information
#
# Table name: zeta_tags
#
#  id         :bigint           not null, primary key
#  deleted_at :datetime
#  name       :string           not null
#  created_at :datetime         not null
#  updated_at :datetime         not null
#  user_id    :bigint           not null
#
# Indexes
#
#  index_zeta_tags_on_deleted_at  (deleted_at)
#  index_zeta_tags_on_lower_name  (lower((name)::text)) UNIQUE
#  index_zeta_tags_on_user_id     (user_id) UNIQUE WHERE (deleted_at IS NULL)
#
require 'rails_helper'

RSpec.describe ZetaTag, type: :model do
  describe 'validations' do
    subject { build(:zeta_tag, name: 'a-name', user: create(:user)) }

    it { should validate_presence_of(:user) }
    it { should validate_presence_of(:name) }
    it do
      should validate_uniqueness_of(:name)
               .case_insensitive
               .with_message('is not available')
    end
    it { should validate_length_of(:name).is_at_most(45) }
  end
end
