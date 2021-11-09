require 'rails_helper'

RSpec.describe Kyc::Processor do
  let(:person_app) { create :person_application, user: create(:user) }
  let(:datum) do
    create :kyc_datum, :manual_review, person_application: person_app
  end
  subject { described_class.new(datum) }

  describe '#process' do
    context 'datum indicates manual review' do
      it 'marks the related person application as awaiting documentation' do
        expect { subject.process }.to change {
            person_app.awaiting_documentation
          }
          .from(false)
          .to(true)
      end

      it 'creates a documentation request'
    end
  end
end
