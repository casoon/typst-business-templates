#import "@local/business-templates:0.9.0": delivery-note

#delivery-note(
  data: json("delivery-note-001.json"),
  company: json("/data/company.json"),
)
