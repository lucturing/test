class AddNewIndCardProducts < ActiveRecord::Migration[7.0]
  def change
    # cp = CardProduct.find_by(external_id: 'cdpt_11hmk5h010qcnaz')
    # if cp
    #   cp.update(
    #     default: false,
    #     eligible_joint: false,
    #     internal_name: 'Yellow Virtual Individual',
    #     primary_color: 'FFF4BF',
    #     secondary_color: '665422',
    #     icon_top_color: '665422',
    #     icon_bottom_color: 'E4CE64',
    #     position: 2,
    #     status: 'active'
    #   )
    # else
    #   CardProduct.create(
    #     external_id: ENV['SERVER_ENV'] == 'preprod' ? 'cdpt_11ghafjv2xr2bc' : 'cdpt_11hmk5h010qcnaz',
    #     modality: 'virtual',
    #     eligible_individual: true,
    #     default: false,
    #     eligible_joint: false,
    #     internal_name: 'Yellow Virtual Individual',
    #     primary_color: 'FFF4BF',
    #     secondary_color: '665422',
    #     icon_top_color: '665422',
    #     icon_bottom_color: 'E4CE64',
    #     position: 2,
    #     status: 'active'
    #   )
    # end

    # CardProduct.create(
    #   external_id: ENV['SERVER_ENV'] == 'preprod' ? 'cdpt_11ghafjv2xr2bc' : 'cdpt_11jdqps21rez23t',
    #   default: true,
    #   modality: 'virtual',
    #   eligible_individual: true,
    #   eligible_joint: false,
    #   internal_name: 'Dark Yellow Virtual Individual',
    #   primary_color: '665422',
    #   secondary_color: 'F1E08A',
    #   icon_top_color: 'F1E08A',
    #   icon_bottom_color: 'FFFFFF',
    #   position: 0,
    #   status: 'active'
    # )
    # CardProduct.create(
    #   external_id: ENV['SERVER_ENV'] == 'preprod' ? 'cdpt_11ghafjv2xr2bc' : 'cdpt_11jdqprq1rez1ns',
    #   modality: 'virtual',
    #   eligible_individual: true,
    #   eligible_joint: false,
    #   internal_name: 'Medium Yellow Virtual Individual',
    #   primary_color: '9C8300',
    #   secondary_color: 'F1E08A',
    #   icon_top_color: 'F1E08A',
    #   icon_bottom_color: 'FFFFFF',
    #   position: 1,
    #   status: 'active'
    # )
    
    # CardProduct.create(
    #   external_id: ENV['SERVER_ENV'] == 'preprod' ? 'cdpt_11ghafjv2xr2bc' : 'cdpt_11jdqb7b1regmnb',
    #   modality: 'virtual',
    #   eligible_individual: true,
    #   eligible_joint: false,
    #   internal_name: 'Light Yellow Virtual Individual',
    #   primary_color: 'FFF4BF',
    #   secondary_color: '665422',
    #   icon_top_color: '665422',
    #   icon_bottom_color: 'E4CE64',
    #   position: 3,
    #   status: 'active'
    # )
  end
end
