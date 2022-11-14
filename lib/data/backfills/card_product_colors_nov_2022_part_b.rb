# do not run this until after the mobile logos have been updated to have dynamic color choices.

existing_virtual = CardProduct.find_by(external_id: 'cdpt_11gja3w0cxgphx')

unless existing_virtual
  puts 'Dont need to do anything - not production env.'
  return
end

# change base colors, turn off default.
existing_virtual.update(
  primary_color: '3EB579',
  secondary_color: '0D342D',
  default: false,
  eligible_individual: false
)

# new virtual card for joint
CardProduct.find_by(id: 'cdpt_11hmk5gs10qcn9m').update(default: true)
CardProduct.find_by(id: 'cdpt_11hmk5h010qcnaz').update(default: true)
