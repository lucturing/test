require 'rails_helper'

RSpec.describe Users::GenerateDefaultZetaTag do
  let!(:user) { create :user }
  subject { described_class.new(user: user) }

  describe '#process' do
    it 'generates a tag for the user' do
      expect { subject.process }.to change { user.zeta_tags.active }
        .from(nil)
        .to(an_object_having_attributes(name: user.name.parameterize))
    end

    context 'user has a tag already' do
      let!(:existing) { create :zeta_tag, user: user }

      it 'does not generate a tag' do
        expect { subject.process }.not_to change { user.zeta_tags.active }
      end
    end

    context 'someone else has this users default tag' do
      let!(:user) { create :user, first_name: 'Franz', last_name: 'Flooferton' }
      let!(:existing) { create :zeta_tag, name: 'franz-flooferton' }

      it 'generates a tag for the user' do
        expect { subject.process }.to change { user.zeta_tags.active&.name }
          .from(nil)
          .to(a_string_matching(/franz-flooferton-[0-9]{4}/))
      end
    end
  end
end
