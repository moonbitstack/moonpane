///|
/// A whole state, in the shape the page sends between two surfaces.
fn whole(name : String) -> String {
  "ticked=1&wrapped=0&size=0.4&name=" + name + "&clicks=2&theme=0"
}

///|
test "the state survives the trip through a line of text" {
  @browser.demo_apply(whole("Ada"))
  assert_eq(@browser.demo_state(), whole("Ada"))
}

///|
test "a name holding the separators is escaped and comes back whole" {
  @browser.demo_apply(whole("a%26b%3Dc%25"))
  assert_eq(@browser.demo_state(), whole("a%26b%3Dc%25"))
  @browser.demo_apply(@browser.demo_state())
  assert_eq(@browser.demo_state(), whole("a%26b%3Dc%25"))
}

///|
test "newlines in a name do not break the line" {
  @browser.demo_apply(whole("two%0Arows"))
  assert_true(!@browser.demo_state().contains("\n"))
  @browser.demo_apply(@browser.demo_state())
  assert_true(@browser.demo_state().contains("name=two%0Arows"))
}

///|
test "the slider is kept inside its range" {
  @browser.demo_apply(whole("Ada") + "&size=1.5")
  assert_true(@browser.demo_state().contains("size=1"))
  @browser.demo_apply(whole("Ada") + "&size=-2")
  assert_true(@browser.demo_state().contains("size=0"))
}

///|
test "a count below zero is not a count" {
  @browser.demo_apply(whole("Ada") + "&clicks=-9")
  assert_true(@browser.demo_state().contains("clicks=0"))
}

///|
test "fields this build does not know are left alone" {
  @browser.demo_apply(whole("Ada"))
  @browser.demo_apply("dial=3&font=mono")
  assert_eq(@browser.demo_state(), whole("Ada"))
}

///|
test "an empty line changes nothing" {
  @browser.demo_apply(whole("Ada"))
  @browser.demo_apply("")
  assert_eq(@browser.demo_state(), whole("Ada"))
}

///|
test "an escape this side did not write is left as it arrived" {
  @browser.demo_apply(whole("100%25%zz"))
  assert_true(@browser.demo_state().contains("100%"))
}
