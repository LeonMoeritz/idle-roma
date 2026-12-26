/* HUD, labels over the map, and the panels. Reads Game, never owns state. */

/* Sticker icons: the same shapes drawn twice, first fat and white, then in colour. */
const ICONS = {
  find_bird: '<path d="M9 41h30v5H9z" fill="#7a2230"/><path d="M21 33h6v9h-6z" fill="#e2950f"/><path d="M22 20Q14 4 2 6q0 14 9 18-3 1-5 0 5 9 16 9z" fill="#ffc629"/><path d="M26 20Q34 4 46 6q0 14-9 18 3 1 5 0-5 9-16 9z" fill="#f0ab17"/><path d="M19 17q0-8 6-8 4 0 5 4l4 2-5 2v14l-5 6-5-6z" fill="#ffdb6e"/><circle cx="26" cy="13" r="1.500" fill="#5a2806"/>',
  find_crown: '<path d="M7 35 4 14l10 8L24 7l10 15 10-8-3 21z" fill="#ffc629"/><path d="m24 7 10 15 10-8-3 21H24z" fill="#f0ab17"/><path d="M7 35h34v7H7z" fill="#e2950f"/><circle cx="24" cy="7" r="3" fill="#cf2b34"/><circle cx="4.500" cy="14" r="2.500" fill="#cf2b34"/><circle cx="43.500" cy="14" r="2.500" fill="#cf2b34"/><circle cx="24" cy="38.500" r="2.500" fill="#3d8bea"/><circle cx="14" cy="38.500" r="2" fill="#36b08f"/><circle cx="34" cy="38.500" r="2" fill="#36b08f"/>',
  find_nugget: '<path d="m6 30 7-15 12-7 12 5 6 14-5 11-15 5-13-3z" fill="#ffc629"/><path d="m25 8 12 5 6 14-5 11-15 5 5-17z" fill="#e2950f"/><path d="m13 15 12-7 3 18-13 2z" fill="#ffe27a"/><path d="m40 3 1.500 4.500L46 9l-4.500 1.500L40 15l-1.500-4.500L34 9l4.500-1.500z" fill="#fff3bd"/>',
  dig: '<path d="M8 11Q24 1 40 11q-9-3-13-2l-1 4h-4l-1-4q-4-1-13 2z" fill="#8a97a8"/><path d="M21.500 9h5v33q-2.500 3-5 0z" fill="#a5612c"/><path d="M4 45q5-9 13-8 6-6 13 0 9-1 14 8z" fill="#c98a3a"/><path d="M12 45q3-5 9-4 7-3 12 4z" fill="#e6b566"/>',
  find_pot: '<path d="M17 5h14v5l-3 3q12 6 12 17 0 9-9 14H17Q8 39 8 30q0-11 12-17l-3-3z" fill="#c8693a"/><path d="M8.500 27h31v7H9z" fill="#5a2806"/><path d="m11 34 4-7 4 7 5-7 5 7 4-7 4 7z" fill="#f3d9a4"/><path d="M15 5h18v4H15z" fill="#a34f28"/>',
  find_paper: '<path d="M9 8h30v32H9z" fill="#f3e3b8"/><path d="M5 5h38v6H5zM5 37h38v6H5z" fill="#c98a3a"/><path d="M14 16h12v3H14zM14 22h20v3H14zM14 28h16v3H14z" fill="#8a6a42"/><circle cx="32" cy="17.500" r="3" fill="#cf2b34"/>',
  find_figure: '<path d="M12 39h24v6H12z" fill="#5f6b7a"/><path d="M16 39q-1-13 5-17l-4-4V6l5 4h5l5-4v12l-3 4q7 5 5 17z" fill="#8fa1ad"/><path d="M27 22h2q7 5 5 17h-7z" fill="#738593"/><circle cx="21.500" cy="14.500" r="1.500" fill="#2f3a46"/><circle cx="27.500" cy="14.500" r="1.500" fill="#2f3a46"/>',
  find_helmet: '<path d="M8 29Q7 9 24 9t16 20v12H29V29H19v12H8z" fill="#c9a24a"/><path d="M28 9.500Q41 12 40 29v12h-6V28q0-13-6-18.500z" fill="#a37d2c"/><path d="M22 3h4v24h-4z" fill="#cf2b34"/><path d="M8 27h32v4H8z" fill="#7d5c1c"/>',
  find_tool: '<path d="m13 6 8 8-4 4-8-8z" fill="#8a97a8"/><path d="m18 15 4-3 20 25-5 5z" fill="#a5612c"/><path d="M5 27h15v15H5z" fill="#f6ead2"/><path d="M20 27l4 4v15l-4-4z" fill="#cdb98f"/><path d="M5 42h15l4 4H9z" fill="#b8a27a"/><circle cx="9" cy="31" r="1.700" fill="#3b1d2a"/><circle cx="16" cy="38" r="1.700" fill="#3b1d2a"/><circle cx="12.500" cy="34.500" r="1.700" fill="#3b1d2a"/>',
  find_coin: '<circle cx="24" cy="24" r="19" fill="#8a97a8"/><circle cx="24" cy="24" r="15" fill="#c7d0d9"/><path d="M19 34v-5q-4-3-3-9 2-7 9-6 6 1 6 7l2 4-3 1v4h-4v4z" fill="#6f7d8c"/>',
  find_crystal: '<path d="m24 3 9 11v22l-9 9-9-9V14z" fill="#7fd0e8"/><path d="m24 3 9 11v22l-9 9z" fill="#4ba6cc"/><path d="m11 21 6 6v12l-6 5-6-6V27z" fill="#a9e2f2"/><path d="m38 24 5 6v9l-5 5-6-5v-9z" fill="#2f86b3"/><path d="m24 3 3 12-3 5-3-5z" fill="#e6f8fd"/>',
  find_mask: '<path d="M9 40h30v6H9z" fill="#7a2230"/><path d="M12 35h24v5H12z" fill="#e2950f"/><path d="M24 7q12 0 12 13 0 11-12 16-12-5-12-16Q12 7 24 7z" fill="#ffc629"/><path d="M24 7q12 0 12 13 0 11-12 16z" fill="#f0ab17"/><path d="M15 19h6v3h-6zM27 19h6v3h-6zM20 28h8v2.500h-8z" fill="#7d4a08"/><path d="m24 1 1.500 4L30 6.500 25.500 8 24 12l-1.500-4L18 6.500 22.500 5z" fill="#fff3bd"/>',
  concierge: '<path d="M6 38h36v6H6z" fill="#5a2806"/><path d="M9 34a15 15 0 0 1 30 0v4H9z" fill="#ffc629"/><path d="M31 21.500A15 15 0 0 1 39 34v4h-7q3-9-1-16.500z" fill="#e2950f"/><path d="M22 14h4v6h-4z" fill="#e2950f"/><circle cx="24" cy="12.500" r="4" fill="#cf2b34"/><path d="m7 15 5 4M41 15l-5 4M12 7l3 5M36 7l-3 5" stroke="#3d8bea" stroke-width="2.500" stroke-linecap="round" fill="none"/>',
  marketing: '<path d="M5 19h9v12H5z" fill="#a81f2d"/><path d="M14 19 34 8v34L14 31z" fill="#ffc629"/><path d="M14 27l20 9v6L14 31z" fill="#e2950f"/><path d="M12 31h8l3 12h-8z" fill="#5a2806"/><path d="M34 19q6 1 6 6t-6 6z" fill="#cf2b34"/><path d="m41 13 4-4 2 2-4 4zM42 24h5v3h-5zM41 36l2-2 4 4-2 2z" fill="#3d8bea"/>',
  staff: '<path d="M29 45V33q0-8 7-8t9 8v12z" fill="#36b08f"/><circle cx="36" cy="17" r="6.500" fill="#c98d5e"/><path d="M29.500 16q0-8 6.500-8t6.500 8q-6-4-13 0z" fill="#3a2a2a"/><path d="M4 45V32q0-9 13-9t13 9v13z" fill="#3a4a7a"/><path d="m12 23 5 6 5-6z" fill="#ffffff"/><path d="m17 27 3 4-3 9-3-9z" fill="#d92f36"/><circle cx="17" cy="13" r="8.500" fill="#f7cfa8"/><path d="M8 13Q7 3 17 3t9 10q-4-5-9-5t-9 5z" fill="#6b4128"/>',
  crown: '<path d="M6 36 3 13l11 9L24 7l10 15 11-9-3 23z" fill="#ffc629"/><path d="M6 36h36v6H6z" fill="#e2950f"/><circle cx="24" cy="29" r="4" fill="#d92f36"/><circle cx="13" cy="31" r="2.500" fill="#3d8bea"/><circle cx="35" cy="31" r="2.500" fill="#3d8bea"/>',
  banner: '<path d="M8 5h32v5H8z" fill="#3f4252"/><path d="M12 10h24v26L24 44 12 36z" fill="#9c1f33"/><path d="M12 13h24v4H12z" fill="#f2b632"/><path d="m24 20 6 7-6 7-6-7z" fill="#f2b632"/>',
  manager: '<path d="M6 15h36v27H6z" fill="#a5612c"/><path d="M6 15h36v12H6z" fill="#c98a3a"/><path d="M17 15V8h14v7h-4v-3h-6v3z" fill="#5a2806"/><path d="M20 23h8v8h-8z" fill="#ffc629"/>',
  goldcar: '<path d="M4 26l5-3 5-10h18l7 10 5 3v10H4z" fill="#ffc629"/><path d="M4 31h40v5H4z" fill="#e2950f"/><path d="M13 22l4-6h6v6zM26 16h5l4 6h-9z" fill="#8fd3f5"/><circle cx="14" cy="36" r="5.500" fill="#3f4252"/><circle cx="34" cy="36" r="5.500" fill="#3f4252"/><path d="m40 4 1.500 4.500L46 10l-4.500 1.500L40 16l-1.500-4.500L34 10l4.500-1.500z" fill="#fff3bd"/>',
  statue: '<path d="M9 40h30v5H9z" fill="#cfc5b2"/><path d="M13 30h22v10H13z" fill="#e9e2d3"/><path d="M18 30c-1-8 1-11 3-14l-2-9 4 3h4l4-3-1 9c3 3 5 7 3 14z" fill="#ffc629"/><path d="M25 30c2-6 1-9 0-12l5-2c3 3 5 7 3 14z" fill="#e2950f"/>',
  signal: '<path d="M21 38h6v9h-6z" fill="#3f4252"/><path d="M18 2h12q5 0 5 5v27q0 5-5 5H18q-5 0-5-5V7q0-5 5-5z" fill="#3f4252"/><circle cx="24" cy="10" r="4.6" fill="#ff4b3e"/><circle cx="24" cy="20.500" r="4.6" fill="#ffc629"/><circle cx="24" cy="31" r="4.6" fill="#3fcf6b"/>',
  train: '<path d="M12 4h24q5 0 5 6v24q0 5-5 5H12q-5 0-5-5V10q0-6 5-6z" fill="#d92f36"/><path d="M12 10h24v13H12z" fill="#bfe9f7"/><path d="M7 27h34v4H7z" fill="#ffffff"/><circle cx="14" cy="35" r="2.6" fill="#ffc629"/><circle cx="34" cy="35" r="2.6" fill="#ffc629"/><path d="M14 40l-5 6h5l3-6zM34 40l5 6h-5l-3-6z" fill="#3f4252"/>',
  plane: '<path d="M24 2q4 2 4 10v6l16 11v5l-16-5v9l6 5v3l-10-3-10 3v-3l6-5v-9L4 34v-5l16-11v-6q0-8 4-10z" fill="#ffffff"/><path d="M24 2q4 2 4 10H20q0-8 4-10z" fill="#4fb3dc"/><path d="M4 34v-5l16-11v5zM44 34v-5L28 18v5z" fill="#2f8f5b"/><path d="M20 38l-6 5v3l10-3 10 3v-3l-6-5z" fill="#d92f36"/>',
  cash: '<g transform="rotate(-11 24 24)"><rect x="3" y="9" width="41" height="25" rx="3" fill="#1f7a48"/><rect x="5.5" y="11.5" width="36" height="20" rx="1.5" fill="#7fd08f"/></g><rect x="2" y="16" width="44" height="25" rx="3" fill="#1f7a48"/><rect x="2" y="14" width="44" height="25" rx="3" fill="#36a866"/><rect x="5" y="17" width="38" height="19" rx="1.5" fill="#c9f2c7"/><circle cx="24" cy="26.5" r="8" fill="#36a866"/><path d="M18.5 31h11v-1.8h-11zM19.5 28.4h1.8v-4h-1.8zM23.1 28.4h1.8v-4h-1.8zM26.7 28.4h1.8v-4h-1.8zM18 23.6h12l-6-3.6z" fill="#f4ffe9"/><path d="M7.5 19.5h4v2h-2v2h-2zM40.5 33.5h-4v-2h2v-2h2z" fill="#36a866"/>',
  gem: '<path d="M14 9h20l9 11-19 21L5 20z" fill="#d8327c"/><path d="M14 9h20l-4 11H18z" fill="#ff8fc0"/><path d="M18 20h12l-6 21z" fill="#ff5a9e"/><path d="M5 20h13l6 21z" fill="#e8408a"/>',
  temple: '<path d="M4 40h40v4H4z" fill="#cdb286"/><path d="M8 20h32v20H8z" fill="#b98a5c"/><path d="M9 20h5v20H9zM18 20h5v20h-5zM26 20h5v20h-5zM35 20h5v20h-5z" fill="#fff3dc"/><path d="M4 20h40v-4L24 5 4 16z" fill="#f2d18c"/><path d="M12 16h24L24 9z" fill="#d92f36"/>',
  crane: '<path d="M8 40h32v5H8z" fill="#7b4a29"/><path d="M12 24h16v16H12z" fill="#f0ad4e"/><path d="M12 30h16v3H12z" fill="#a86a3c"/><path d="M30 8h5v32h-5z" fill="#d92f36"/><path d="M6 8h36v5H6z" fill="#d92f36"/><path d="M11 13h2v7h-2z" fill="#3f4252"/><path d="M8 19h8v5H8z" fill="#fff3dc"/>',
  festa: '<path d="M7 43 18 16l15 15z" fill="#ffc629"/><path d="m11 33 5 7-9 3zM15 23l12 12-5 2-9-9z" fill="#d92f36"/><path d="M30 6h5v5h-5zM40 18h5v5h-5zM21 6l4 2-3 4z" fill="#ff6fa3"/><path d="M36 28l7 2-2 5zM37 10l4-3 2 5z" fill="#3d8bea"/><path d="M26 18c4-1 4-6 8-7M30 24c4 0 5-4 10-3" stroke="#35b89a" stroke-width="3" fill="none"/>',
  goals: '<path d="M9 8h30v36H9z" fill="#c98a3a"/><path d="M13 13h22v27H13z" fill="#fffaf0"/><path d="M17 4h14v8H17z" fill="#77757c"/><path d="m16 20 2 2 4-4M16 28l2 2 4-4" stroke="#d92f36" stroke-width="2.6" fill="none"/><path d="M25 19h8v2.4h-8zM25 27h8v2.4h-8zM17 34h16v2.4H17z" fill="#b9aeb8"/>',
  gear: '<path d="M20 4h8l1 6 4 2 6-3 5 7-5 4v5l5 4-5 7-6-3-4 2-1 6h-8l-1-6-4-2-6 3-5-7 5-4v-5l-5-4 5-7 6 3 4-2z" fill="#8f86a3"/><circle cx="24" cy="23" r="7" fill="#fff"/>',
  lock: '<path d="M14 22v-6a10 10 0 0 1 20 0v6" stroke="#8f86a3" stroke-width="5" fill="none"/><path d="M9 21h30v22H9z" fill="#ffc629"/><path d="M22 28h4v9h-4z" fill="#8a5a0a"/>',
  clock: '<circle cx="24" cy="24" r="19" fill="#fff"/><path d="M24 13v11l7 5" fill="none" stroke="#3b1d2a" stroke-width="4.500" stroke-linecap="round" stroke-linejoin="round"/>',
  guide: '<path d="M10 45c0-10 5-15 14-15s14 5 14 15z" fill="#d92f36"/><path d="M15 15h18v15H15z" fill="#f3c39b"/><path d="M6 15h36v4H6z" fill="#f2d18c"/><path d="M14 6h20v9H14z" fill="#ffe3a0"/><path d="M14 12h20v3H14z" fill="#d92f36"/><path d="M19 22h2.500v4H19zM27 22h2.500v4H27z" fill="#3a2a2a"/>',
  post: '<path d="M20 34h8v12h-8z" fill="#8a5a34"/><path d="M8 18C8 5 40 5 40 18v18H8z" fill="#d92f36"/><path d="M8 18C8 5 40 5 40 18z" fill="#ee4a4f"/><path d="M13 3h22v15H13z" fill="#fffaf0"/><path d="m13 3 11 9 11-9" stroke="#c9a24a" stroke-width="2.2" fill="none"/><path d="M11 17h26v3.600H11z" fill="#3b1d2a"/><path d="M16 25h16v7H16z" fill="#ffc629"/>',
  watch: '<path d="M3 25C10 14 17 10 24 10s14 4 21 15c-7 11-14 15-21 15S10 36 3 25z" fill="#fffaf0"/><circle cx="24" cy="25" r="11.5" fill="#ffc629"/><circle cx="24" cy="25" r="9" fill="#d92f36"/><circle cx="24" cy="21.500" r="3" fill="#fff"/><path d="M18.500 31.500c0-4 2-6 5.500-6s5.500 2 5.500 6q-5.500 4-11 0z" fill="#fff"/><path d="M3 25C10 14 17 10 24 10s14 4 21 15" fill="none" stroke="#3b1d2a" stroke-width="3.500" stroke-linecap="round"/>',
  person: '<circle cx="24" cy="15" r="9" fill="#fff"/><path d="M8 43c0-11 6-16 16-16s16 5 16 16z" fill="#fff"/>',
  gelato: '<path d="M14 24h20L24 45z" fill="#e0913c"/><circle cx="17" cy="19" r="8" fill="#ff8fc0"/><circle cx="31" cy="19" r="8" fill="#8ee0b0"/><circle cx="24" cy="11" r="8" fill="#fff0c2"/>',
  lamp: '<path d="M22 20h4v24h-4z" fill="#3f4252"/><path d="M15 43h18v3H15z" fill="#3f4252"/><path d="M15 8h18l-4 13H19z" fill="#ffd23c"/><path d="M13 4h22v5H13z" fill="#3f4252"/>',
  vespa: '<circle cx="12" cy="37" r="7" fill="#3f4252"/><circle cx="37" cy="37" r="7" fill="#3f4252"/><path d="M5 34c0-9 6-12 13-12h5l3 9h5l-3-21h-5V7h8l5 27H31l-3 3H19c0-5-9-8-14-3z" fill="#35b89a"/><path d="M8 18h14v4H8z" fill="#7b4a29"/>',
  parking: '<rect x="6" y="5" width="36" height="38" rx="8" fill="#2468d8"/><rect x="9" y="8" width="30" height="32" rx="6" fill="none" stroke="#fff" stroke-width="2.4"/><path d="M18 34V14h8a6.6 6.6 0 0 1 0 13.2h-3V34zM23 18.6v4.2h2.6a2.1 2.1 0 0 0 0-4.2z" fill="#fff"/>',
  bus: '<path d="M5 12h38v26H5z" fill="#d92f36"/><path d="M8 22h32v8H8z" fill="#bfe9f7"/><path d="M5 9h38v4H5z" fill="#ffc629"/><circle cx="14" cy="38" r="5" fill="#3f4252"/><circle cx="34" cy="38" r="5" fill="#3f4252"/><circle cx="14" cy="6" r="3.500" fill="#f3c39b"/><circle cx="24" cy="6" r="3.500" fill="#9b6546"/><circle cx="34" cy="6" r="3.500" fill="#f3c39b"/>',
  boat: '<path d="M4 28h40l-7 13H11z" fill="#d92f36"/><path d="M10 18h28v4H10z" fill="#ffc629"/><path d="M13 22h3v6h-3zM32 22h3v6h-3z" fill="#7b4a29"/><path d="M2 40c5-4 8-4 11 0 4-4 8-4 11 0 4-4 8-4 11 0 3-4 7-4 11 0v5H2z" fill="#37bdea"/>',
  balloon: '<path d="M24 3c11 0 16 8 16 15 0 8-8 13-11 18H19C16 31 8 26 8 18 8 11 13 3 24 3z" fill="#d92f36"/><path d="M24 3c5 0 7 8 7 15s-3 13-4 18h-6c-1-5-4-11-4-18s2-15 7-15z" fill="#ffc629"/><path d="M19 38h10v7H19z" fill="#a86a3c"/>',
  globe: '<circle cx="24" cy="24" r="19" fill="#36a9e2"/><path d="M9 14c5-7 12-9 17-8l2 5-6 4 1 5-7 2-2 6-6-3zM28 22l8-5 6 4c1 5-1 12-6 16l-5-4-1-6z" fill="#8fcb52"/><path d="M17 33l6 2 1 7-6-2z" fill="#8fcb52"/><path d="m19 25 24-13-9 24-5-8z" fill="#fff"/><path d="m29 28 14-16-9 24z" fill="#d92f36"/>',
  star: '<path d="m24 4 6 13 14 2-10 10 2 15-12-7-12 7 2-15L4 19l14-2z" fill="#ffc629"/><path d="m24 4 6 13 14 2-10 10 2 15-12-7z" fill="#f3ae1a"/>',
  bag: '<path d="M17 14V6h14v8h-4v-4h-6v4z" fill="#5a2806"/><path d="M5 13h38v29H5z" fill="#c9702c"/><path d="M11 13h5v29h-5zM32 13h5v29h-5z" fill="#ffc629"/><path d="M5 34h38v8H5z" fill="#5a2806" opacity=".22"/>',
  car: '<path d="M4 25l6-3 5-10h18l6 10 5 3v11H4z" fill="#3d8bea"/><path d="M4 31h40v5H4z" fill="#2468d8"/><path d="M14 22l4-6h5v6zM26 16h5l4 6h-9z" fill="#d8f1ff"/><circle cx="14" cy="36" r="5.500" fill="#3f4252"/><circle cx="34" cy="36" r="5.500" fill="#3f4252"/>',
  seat: '<path d="M12 4h12q4 0 4 4v20H12q-4 0-4-4V8q0-4 4-4z" fill="#d92f36"/><path d="M8 25h28q5 0 5 5v5H13q-5 0-5-5z" fill="#a81f2d"/><path d="M14 35h5v9h-5zM31 35h5v9h-5z" fill="#3f4252"/>',
  bed: '<path d="M2 8h7v35H2zM39 22h7v21h-7z" fill="#7b4a29"/><path d="M9 28h30v10H9z" fill="#9db4d6"/><path d="M19 20h15q6 0 6 6v12H19z" fill="#2f7fdb"/><path d="M9 17h6q5 0 5 5v6H9z" fill="#ffffff"/>',
  smile: '<circle cx="24" cy="24" r="20" fill="#ffc629"/><circle cx="17" cy="19" r="3" fill="#5a2806"/><circle cx="31" cy="19" r="3" fill="#5a2806"/><path d="M13 27h22q-2 10-11 10T13 27z" fill="#5a2806"/>',
  fire: '<path d="M25 2c1 9 13 13 13 26a14 15 0 0 1-28 0c0-7 4-10 6-15 1 4 3 6 5 6 1-6-1-11 4-17z" fill="#f2512b"/><path d="M24 21c1 6 7 8 7 14a7 8 0 0 1-14 0c0-6 5-8 7-14z" fill="#ffd23c"/>',
  police: '<path d="m24 2 17 6v15c0 11-7 18-17 23C14 41 7 34 7 23V8z" fill="#2f62c9"/><path d="m24 10 4 8 9 1-6.500 6 1.500 9-8-4-8 4 1.500-9L11 19l9-1z" fill="#ffc629"/>',
  medic: '<path d="M6 6h36v36H6z" fill="#e0343c"/><path d="M19 11h10v8h8v10h-8v8H19v-8h-8V19h8z" fill="#fff"/>',
  clean: '<path d="M11 15h26l-3 30H14z" fill="#35a05a"/><path d="M8 9h32v6H8zM19 4h10v5H19z" fill="#277a44"/><path d="M16.500 20h3l1 20h-3zM22.500 20h3v20h-3zM28.500 20h3l-1 20h-3z" fill="#dff6e2"/>',
  sun: '<path d="m24 1 5 7 8-3 1 9 8 3-5 7 5 7-8 3-1 9-8-3-5 7-5-7-8 3-1-9-8-3 5-7-5-7 8-3 1-9 8 3z" fill="#ff9d2e"/><circle cx="24" cy="24" r="12" fill="#ffd23c"/>',
  moon: '<path d="M31 4A20 20 0 1 0 44 31 17 17 0 0 1 31 4z" fill="#ffe9a6"/><path d="m37 8 1.500 4 4 1.500-4 1.500-1.500 4-1.500-4-4-1.500 4-1.500z" fill="#fff"/>',
  up: '<path d="M24 5 43 25H31v18H17V25H5z" fill="#ffc629"/>',
  sound: '<path d="M6 18h9l11-9v30l-11-9H6z" fill="#7d2f86"/><path d="M32 16c5 5 5 11 0 16M37 11c8 8 8 18 0 26" stroke="#7d2f86" stroke-width="4" fill="none"/>'
};
/* Every city has its own bank note, so that nobody takes the money of one for that of another: cash is Rome's, cash_<city> the others'.
   Colours: edge, face, paper, the note behind, the picture; then what is on it. */
const note = (edge, face, paper, behind, ink, pic) => `<g transform="rotate(-11 24 24)"><rect x="3" y="9" width="41" height="25" rx="3" fill="${edge}"/><rect x="5.5" y="11.5" width="36" height="20" rx="1.5" fill="${behind}"/></g><rect x="2" y="16" width="44" height="25" rx="3" fill="${edge}"/><rect x="2" y="14" width="44" height="25" rx="3" fill="${face}"/><rect x="5" y="17" width="38" height="19" rx="1.5" fill="${paper}"/><circle cx="24" cy="26.5" r="9" fill="${face}"/>${pic.replace(/INK/g, ink).replace(/FACE/g, face)}<path d="M7.5 19.5h4v2h-2v2h-2zM40.5 33.5h-4v-2h2v-2h2z" fill="${face}"/>`;
ICONS.cash_paris = note('#1b4a8f', '#2f7fdb', '#cfe6ff', '#86b8f0', '#f5faff', '<path d="M23.300 18.500h1.400l.7 5.500 1.300 3.700 2.900 4.800h-3.400a2.300 2.300 0 0 0-4.400 0h-3.400l2.900-4.800 1.300-3.700z" fill="INK"/><path d="M21 27.300h6v1h-6zM22.300 23.500h3.400v.9h-3.400z" fill="FACE"/>');
ICONS.cash_gastein = note('#4f2f96', '#8055d6', '#e4d8ff', '#b79af0', '#fbf8ff', '<path d="M16.800 31.500l5.700-11 3.300 5.500 1.700-2.300 3.700 7.800z" fill="INK"/><path d="M20.200 24.900l1.300 1.200 1.200-1.300 1.200 1.300 1.200-1 .5.900-1.700 1.500-1.200-1.300-1.200 1.300-1.400-1.300-1 .7z" fill="FACE"/>');
ICONS.cash_berlin = note('#2f3a44', '#5d7384', '#dbe6ec', '#a3b8c4', '#f7fafb', '<path d="M23.600 18.300h.8v3.300h-.8zM22.900 25h2.200l.700 7.500h-3.600z" fill="INK"/><circle cx="24" cy="23.600" r="2.500" fill="INK"/><path d="M21.700 23.200h4.600v.8h-4.600z" fill="FACE"/>');
ICONS.cash_cairo = note('#97430c', '#e8761c', '#ffe3b8', '#f7b36b', '#fff6e0', '<path d="M17 31.200l5.800-9.700 5.800 9.700z" fill="INK"/><path d="M22.800 21.500l5.800 9.700h-3.300z" fill="#ffcf8a"/><path d="M25.900 26.300l1.300-2 4 6.900h-1.700z" fill="INK"/><circle cx="28.300" cy="21.300" r="1.700" fill="INK"/>');
ICONS.cash_shanghai = note('#0c5f6b', '#12a0a8', '#c9f4f2', '#7fd3d3', '#f3fffd', '<path d="M24 19.200c2.200 1.700 2.600 4 1 6.300 2.500-1.300 4.600-.5 5.700 1.700-2.500 1-4.500.4-5.700-1.400.6 2.600-.6 4.500-3 5.400-1-2.500-.3-4.400 1.600-5.600-2.700.5-4.500-.7-5-3.100 2.600-.6 4.500.3 5.400 2.400-1-2.500-.9-4.200 0-5.700z" fill="INK"/>');
ICONS.cash_kyoto = note('#8c1526', '#d92f3d', '#ffe0dc', '#f29a98', '#fff6f0', '<path d="M17.500 20.800q6.500 1.700 13 0l-.6 2.500H18.100zM18.700 25h10.600v1.600H18.700zM19.900 22.500h2v10h-2zM26.100 22.500h2v10h-2zM23.300 22.500h1.400v3h-1.400z" fill="INK"/>');
const icon = (n, plain) => `<svg ${n.startsWith('cash') ? 'class="cash" viewBox="0 4 48 40"' : 'viewBox="-3 -3 54 54"'} aria-hidden="true">${plain ? '' : `<g stroke="#fff" stroke-width="8" stroke-linejoin="round">${ICONS[n].replace(/stroke="[^"]*" stroke-width="([\d.]+)"/g, (m, w) => `stroke="#fff" stroke-width="${+w + 8}"`)}</g>`}<g>${ICONS[n]}</g></svg>`;
const $ = (s, r = document) => r.querySelector(s);
const CROSS = '<svg viewBox="0 0 20 20"><path d="m4 4 12 12M16 4 4 16" stroke="currentColor" stroke-width="4" stroke-linecap="round"/></svg>';
const BY_HERO = (c) => c.landmarks.find((l) => l.id === c.hero);
const cashHtml = (id, v = '') => `<span class="amt">${icon('cash', 1)}<b id="${id}">${v}</b></span>`;

const UI = {
  mode: null, land: null, buy: 1, tags: {}, floats: [], bubbles: [], tab: 'projects', thumbs: {}, thumbQ: [],

  init() {
    $('#cashI').innerHTML = icon('cash', 1); $('#gemI').innerHTML = icon('gem', 1); $('#gear').innerHTML = icon('gear');
    $('#dock').innerHTML = [['list', 'temple', 'Sights'], ['projects', 'crane', 'Build'], ['world', 'globe', 'World'], ['festa', 'festa', 'Festa'], ['goals', 'goals', 'Goals']].map(([m, i, t]) => `<button id="d-${m}" data-mode="${m}"><i>${icon(i)}</i><span>${t}</span><em hidden></em></button>`).join('');
    $('#world .x').innerHTML = CROSS; $('#starI').innerHTML = icon('star', 1); $('#world .x').onclick = () => this.closeWorld();
    $('#cards').onclick = (e) => { const li = e.target.closest('[data-city]'); if (!li) return; Sound.wake(); const c = cityOf(li.dataset.city); if (!e.target.closest('.buy')) { Sound.play('tap'); this.pick(c); } else c === CITY ? this.closeWorld() : view.travel(c.id); };
    for (let i = 0; i < 16; i++) { const e = document.createElement('div'); e.className = 'float'; e.hidden = true; $('#labels').append(e); this.floats.push({ e, t: 9 }); }
    for (let i = 0; i < 2; i++) { const e = document.createElement('div'); e.className = 'say'; e.hidden = true; $('#labels').append(e); this.bubbles.push({ e, next: 5 + i * 12, p: null }); }
    $('#dock').onclick = (e) => { const b = e.target.closest('button'); if (b) { Sound.wake(); Sound.play('tap'); if (b.dataset.mode === 'world') return this.openWorld(); this.mode === b.dataset.mode ? this.close() : this.show(b.dataset.mode); } };
    $('#gear').onclick = () => { Sound.wake(); this.mode === 'settings' ? this.close() : this.show('settings'); };
    $('#vip').onclick = () => view.followVip(); $('#alert').onclick = () => this.seeCall();
    $('#festaLeft').onclick = () => this.show('festa'); $('#clock').onclick = () => { Sound.wake(); Sound.play('tap'); this.mode === 'list' ? this.close() : this.show('list'); };
    const sheet = $('#sheet');
    sheet.addEventListener('click', (e) => { const b = e.target.closest('[data-do]'); if (b && !b.disabled) this.act(b.dataset.do, b.dataset.v); });
    /* Holding the upgrade button keeps buying. */
    let hold = 0; const stop = () => { clearTimeout(hold); hold = 0; };
    sheet.addEventListener('pointerdown', (e) => { if (!e.target.closest('#buy')) return; const again = (ms) => { hold = setTimeout(() => { const l = this.land; if (!l || $('#buy')?.disabled) return stop(); const s = Game.stage(l.id); this.held = true; Game.upgrade(l, this.buy); this.refresh(); if (Game.stage(l.id) !== s) return stop(); again(Math.max(60, ms * 0.85)); }, ms); }; this.held = false; again(380); });
    for (const ev of ['pointerup', 'pointercancel', 'blur']) addEventListener(ev, stop);
  },
  /* Called whenever a city has just been built: fresh labels for its attractions. */
  enter() {
    for (const id in this.tags) this.tags[id].el.remove(); this.tags = {}; this.close(); this.thumbQ = []; for (const f of this.floats) f.t = 9; for (const b of this.bubbles) { b.p = null; b.e.hidden = true; b.next = 6 + Math.random() * 12; }
    for (const l of LANDMARKS) {
      const b = document.createElement('button'); b.className = 'tag'; b.setAttribute('aria-label', l.name); b.innerHTML = `<u></u><span class="own">${icon('person', 1)}<b></b></span><span class="lock">${icon('lock', 1)}<b></b></span><span class="shut">${icon('moon', 1)}<b>${l.hours ? clockText(l.hours[0]) : ''}</b></span><em>${icon('up', 1)}</em><strong>${l.name}</strong>`;
      b.onclick = () => this.open(l); $('#labels').prepend(b); this.tags[l.id] = { el: b, pie: $('u', b), n: $('.own b', b), price: $('.lock b', b) };
    }
    this.hint = !Game.s.seen || !Game.s.total; $('#view').setAttribute('aria-label', `Map of ${CITY.name}. Drag to move, scroll or pinch to zoom, tap an attraction to open it.`); this.refresh();
  },

  /* ---- world menu ---- */
  openWorld() {
    this.close(); $('#pins').innerHTML = CITIES.map((c) => `<button data-pin="${c.id}"><b>${c.name}</b><small></small></button>`).join(''); $('#pins').onclick = (e) => { const b = e.target.closest('[data-pin]'); if (b) { Sound.play('tap'); this.pick(cityOf(b.dataset.pin)); } };
    $('#cards').innerHTML = CITIES.map((c) => { const h = BY_HERO(c), n = 5; this.wantThumb(h, n); return `<li data-city="${c.id}" class="${Game.isOpen(c) ? '' : 'shut'}"><img data-thumb="${h.id}${n}" alt="" src="${this.thumbs[h.id + n] || ''}"><div><b>${c.name}</b><small>${c.text}</small></div><p></p><button class="buy"></button></li>`; }).join('');
    Globe.show(CITY); document.body.classList.add('globe'); $('#world').hidden = false; this.refreshWorld(); this.pick(CITY);
  },
  closeWorld(now) { if (this.busy && !now) return; Globe.open = false; document.body.classList.remove('globe'); $('#world').hidden = true; },
  pick(c) { Globe.look(c); document.querySelectorAll('#cards li').forEach((e) => e.classList.toggle('on', e.dataset.city === c.id)); },
  flying(on) { this.busy = on; $('#world').classList.toggle('busy', on); },
  pin(c, x, y, ok) { const e = $(`[data-pin="${c.id}"]`); if (!e) return; const h = $('#world .how').getBoundingClientRect(); e.hidden = !ok || (y - 46 < h.bottom && x - 50 < h.right); /* not under the text at the top */ e.style.transform = `translate(${x.toFixed(1)}px,${Math.max(58, y).toFixed(1)}px)`; },
  refreshWorld() {
    const all = Game.stars(), put = (e, v) => { if (e.innerHTML !== v) e.innerHTML = v; }; put($('#stars'), String(all)); put($('#starsT'), all === 1 ? 'star' : 'stars');
    for (const c of CITIES) {
      const li = $(`[data-city="${c.id}"]`), open = Game.isOpen(c), been = !!Game.w.cities[c.id], n = Game.starsIn(c), max = c.landmarks.length * 5;
      put($('p', li), open ? `<span class="amt">${icon('star', 1)}<b>${n}</b></span> of ${max}${been ? `<span class="amt">${icon('cash', 1)}<b>${fmt(Game.incomeIn(c) * (c === CITY ? 1 : OFFLINE.rate))}/s</b></span>` : ''}` : `Opens at <span class="amt">${icon('star', 1)}<b>${c.stars}</b></span> You have ${all}`);
      const w = Game.waitingIn(c); put($('button', li), c === CITY ? '<span>You are here</span>' : !open ? `<span>${c.stars - all} more star${c.stars - all > 1 ? 's' : ''}</span>` : w >= 1 ? `<span>Travel</span><span class="amt">${icon('cash', 1)}<b>+${fmt(w)}</b></span>` : '<span>Travel</span>');
      $('button', li).disabled = !open; put($(`[data-pin="${c.id}"] small`), c === CITY ? 'You are here' : open ? (been ? `+${fmt(w)} bank notes` : 'New city') : `Locked`); $(`[data-pin="${c.id}"]`).classList.toggle('shut', !open);
    }
  },
  /* Title card that hides the rebuild. */
  curtain(c) { const e = document.createElement('div'); e.className = 'curtain'; e.innerHTML = `<b>${c.name}</b><small>${c.tagline}</small>`; document.body.append(e); return e; },
  welcome(c) { this.sign('Welcome to', c.name, c.text); },

  act(what, v) {
    Sound.wake(); const l = this.land;
    if (what === 'close') return this.close();
    if (what === 'mode') { this.buy = /\d/.test(v) ? +v : v; Sound.play('tap'); }
    if (what === 'buy') { if (this.held) { this.held = false; return; } Game.upgrade(l, this.buy); }
    if (what === 'unlock') Game.unlock(l);
    if (what === 'hire') Game.hire(v ? BY_ID[v] : l);
    if (what === 'goto') { const t = BY_ID[v]; view.focus(t); return this.open(t); }
    if (what === 'project') Game.build(PROJECTS.find((p) => p.id === v));
    if (what === 'tab') { Sound.play('tap'); this.tab = v; this.render(); $('#sheet .body').scrollTop = 0; }
    if (what === 'service') Game.improve(SERVICES.find((p) => p.id === v));
    if (what === 'call') this.seeCall();
    if (what === 'festa') Game.startFesta();
    if (what === 'claim') { const g = Game.claim(+v); if (g) { Sound.play('vip'); this.toast(`Goal reached: +${g} gems`); this.render(); } }
    if (what === 'mute') { Game.s.muted = !Game.s.muted; Sound.wake(); Sound.play('tap'); this.render(); }
    if (what === 'preview') { view.setPreview(+v); if (+v) { view.cam.tDist = Math.max(view.cam.tDist, 120); } this.render(); }
    if (what === 'time') { Game.w.day = +v * DAY.hour; Sound.play('tap'); }
    if (what === 'skip') { const c = Game.incomeIn(CITY) * 3600; Game.earn(c); this.toast(`+${fmt(c)} bank notes`); Sound.play('vip'); }
    if (what === 'gems') { Game.s.gems += 50; Sound.play('vip'); }
    if (what === 'cities') { Game.w.openAll = true; Sound.play('vip'); this.render(); this.toast('Every city is open. See the World menu.'); }
    if (what === 'reset') { if (this.sure) { this.sure = false; Game.reset(); this.toast('Fresh start. Back to one old fountain.'); return; } this.sure = true; this.render(); }
    this.refresh();
  },

  open(l) {
    Sound.play('tap'); this.land = l; this.hint = false; Game.s.seen = true; view.select(l); view.focus(l, !!Game.lv(l.id) || view.cam.tDist > 130); this.show('land');
    for (let s = 1; s <= 5; s++) this.wantThumb(l, s);
  },
  /* Fly to whatever the city services are dealing with. */
  seeCall() { const j = view.services.now.job; if (!j) return; Sound.wake(); Sound.play('tap'); view.look(j.q.x, j.q.z, 50); },
  openServices(p) { Sound.play('tap'); this.tab = 'services'; view.look(p.q.x, p.q.z, 58); this.show('projects'); },
  keyOf() { const s = Game.s, l = this.land; return this.mode === 'land' ? l.id + Game.stage(l.id) + !!s.guides[l.id] : this.mode + this.tab + [s.projects, s.quests, s.levels].map((o) => Object.keys(o).length) + SERVICES.map((v) => Game.service(v.id)); },
  show(mode) { this.mode = mode; if (mode !== 'land') { this.land = null; view.select(null); } if (mode === 'list') LANDMARKS.forEach((l) => this.wantThumb(l, Game.stage(l.id) || 1)); this.sure = false; this.render(); const s = $('#sheet'); s.hidden = false; document.body.classList.add('open'); s.classList.remove('in'); void s.offsetWidth; s.classList.add('in'); s.scrollTop = 0; this.refresh(); },
  close() { this.mode = null; this.land = null; view.select(null); $('#sheet').hidden = true; document.body.classList.remove('open'); view.cam.tLift = view.cam.tSide = 0; document.querySelectorAll('#dock button').forEach((b) => b.classList.remove('on')); },

  render() {
    const m = this.mode; if (!m) return; const l = this.land, s = $('#sheet');
    this.key = this.keyOf();
    s.innerHTML = `<header><h2>${{ list: 'Sights', projects: 'Build', festa: 'Festa', goals: 'Goals', settings: 'Settings', away: 'Welcome back' }[m] || l.name}</h2><button class="x" data-do="close" aria-label="Close">${CROSS}</button></header><div class="body">${this['p_' + m](l)}</div>`;
    s.dataset.mode = m; document.querySelectorAll('#dock button').forEach((b) => b.classList.toggle('on', b.dataset.mode === m));
  },

  p_land(l) {
    const st = Game.stage(l.id);
    const strip = `<ol class="stages">${STAGE_NAMES.map((n, i) => `<li class="${i + 1 < st ? 'past' : i + 1 === st ? 'now' : i === st ? 'next' : 'far'}"><img data-thumb="${l.id}${i + 1}" alt="" src="${this.thumbs[l.id + (i + 1)] || ''}"><b>${n}</b><small>Level ${STAGE_LEVELS[i]}</small></li>`).join('')}</ol>`;
    if (!st) return `<p class="fact">${l.fact}</p>${strip}<button class="buy" data-do="unlock" id="unlock"><span>Open this attraction</span>${cashHtml('uc', fmt(l.unlock))}</button>`;
    return `<div class="lvl"><b id="lv"></b><div class="bar"><i id="lb"></i></div><span id="ln"></span></div>${strip}
      <dl><div><dt>Per tour</dt><dd>${cashHtml('pt')}</dd></div><div><dt>Tour time</dt><dd id="tt"></dd></div><div><dt>Per second</dt><dd>${cashHtml('ps')}</dd></div></dl>
      <p class="hours"><i id="ohI"></i><span id="oh"></span></p>
      <div class="seg" role="group" aria-label="How many levels to buy">${[[1, 'x1'], [10, 'x10'], ['next', 'Next look'], ['max', 'Max']].map(([v, t]) => `<button data-do="mode" data-v="${v}">${t}</button>`).join('')}</div>
      <button class="buy" id="buy" data-do="buy"><span><span id="bn"></span><small id="bg"></small></span>${cashHtml('bc')}</button>
      ${Game.s.guides[l.id] ? `<p class="hired">${icon('guide', 1)}<span><b>${l.guideName}</b> leads the tours here. Twice the speed.</span></p>` : `<button class="hire" id="hire" data-do="hire">${icon('guide', 1)}<span>Hire ${l.guideName}<small>Tours run twice as fast</small></span>${cashHtml('hc', fmt(l.guide))}</button>`}`;
  },
  p_list() { return `<ul class="rows">${LANDMARKS.map((l) => { const lv = Game.lv(l.id), s = Game.stage(l.id); return `<li><button data-do="goto" data-v="${l.id}"><img class="${lv ? '' : 'far'}" data-thumb="${l.id}${s || 1}" alt="" src="${this.thumbs[l.id + (s || 1)] || ''}"><span><b>${l.name}</b><small id="ll-${l.id}"></small></span>${lv ? `<span class="rate">${cashHtml('lr-' + l.id)}<small>per second</small></span>` : cashHtml('lu-' + l.id, fmt(l.unlock))}</button></li>`; }).join('')}</ul>`; },
  p_projects() {
    const tabs = [['projects', 'Projects'], ['services', 'Services']]; if (!tabs.some((t) => t[0] === this.tab)) this.tab = 'projects';
    return `<div class="seg" role="group" aria-label="What to build">${tabs.map(([v, t]) => `<button class="${v === this.tab ? 'on' : ''}" data-do="tab" data-v="${v}">${t}</button>`).join('')}</div>` + this['t_' + this.tab]();
  },
  t_services() {
    return `<button class="line call" id="call" data-do="call"><i></i><span><b id="callN"></b><small id="callT"></small></span></button><ul class="rows">${SERVICES.map((v) => {
      const lv = Game.service(v.id), g = SERVICE.gems(lv), n = lv + 1, next = SERVICE.gems(n) > g ? `${SERVICE.gems(n)} gems per call` : SERVICE.looks.includes(n) ? 'bigger station' : 'faster crew';
      return `<li><i>${icon(v.id)}</i><span><b>${v.name}</b><small>Level ${lv}, ${g} gem${g > 1 ? 's' : ''} per call.${lv < SERVICE.max ? `<br>Next: ${next}` : ''}</small></span>${lv < SERVICE.max ? `<button class="mini" data-do="service" data-v="${v.id}" data-cost="${Game.serviceCost(v)}" aria-label="Upgrade ${v.name}">${cashHtml('sc-' + v.id, fmt(Game.serviceCost(v)))}</button>` : '<strong>Max</strong>'}</li>`; }).join('')}</ul><p class="fact">Each call earns gems once it is dealt with. Higher levels are quicker on the scene.</p>`;
  },
  t_projects() { return `<ul class="rows">${PROJECTS.map((p) => `<li class="${Game.s.projects[p.id] ? 'done' : ''}"><i>${icon(p.icon)}</i><span><b>${p.name}</b><small>${p.text}${p.mult > 1 ? ` All income x${p.mult}.` : ''}</small></span>${Game.s.projects[p.id] ? '<strong>Built</strong>' : `<button class="mini" data-do="project" data-v="${p.id}" data-cost="${p.cost}">${cashHtml('pc-' + p.id, fmt(p.cost))}</button>`}</li>`).join('')}</ul>`; },
  p_festa() { return `<div class="party">${icon('festa')}<p>Throw a street party and every attraction earns <b>double</b>. Parties stack up to ${FESTA.max / 60} minutes.</p></div><p class="left" id="fl"></p><button class="buy gem" id="fb" data-do="festa"><span>Add ${FESTA.seconds / 60} minutes</span><span class="amt">${icon('gem', 1)}<b>${FESTA.gems}</b></span></button><p class="fact">Gems come from goals and from ${CITY.vip.name}, who strolls through town every minute or two.</p>`; },
  p_goals() { const q = Game.openQuests(), n = Object.keys(Game.s.quests).length; return q.length ? `<ul class="rows goals">${q.map((o) => `<li><span><b>${o.q.text}</b><span class="bar"><i id="qb-${o.i}"></i></span><small id="qt-${o.i}"></small></span><button class="mini gem" id="qc-${o.i}" data-do="claim" data-v="${o.i}"><span class="amt">${icon('gem', 1)}<b>${o.q.gems}</b></span></button></li>`).join('')}</ul><p class="fact">${n} of ${QUESTS.length} goals reached</p>` : '<p class="fact">Every goal reached. ' + CITY.name + ' is yours.</p>'; },
  p_settings() {
    return `<button class="line" data-do="mute">${icon('sound', 1)}<span>Sound</span><b>${Game.s.muted ? 'Off' : 'On'}</b></button>
      <p class="fact">Drag to move, pinch or scroll to zoom. Turn the map with two fingers, a right-click drag, or Q and E.</p>
      <h3>Prototype tools</h3><p class="fact">Look at every attraction at a given stage. This changes only what you see, not your progress.</p>
      <div class="seg" role="group" aria-label="Preview stage">${['Off', 1, 2, 3, 4, 5].map((v, i) => `<button class="${view.preview === i ? 'on' : ''}" data-do="preview" data-v="${i}">${v}</button>`).join('')}</div>
      <p class="fact">Change the time of day.</p>
      <div class="seg" role="group" aria-label="Time of day">${[[6, 'Dawn'], [12, 'Noon'], [18.3, 'Sunset'], [21, 'Evening'], [1, 'Night']].map(([h, t]) => `<button data-do="time" data-v="${h}">${t}</button>`).join('')}</div>
      <div class="pair"><button class="line" data-do="skip"><span>Add an hour of income</span></button><button class="line" data-do="gems"><span>Add 50 gems</span></button></div>
      <button class="line" data-do="cities" ${Game.w.openAll ? 'disabled' : ''}><span>${Game.w.openAll ? 'Every city is open' : 'Open every city'}</span></button>
      <button class="line danger" data-do="reset"><span>${this.sure ? 'Tap again to erase all progress' : 'Start over'}</span></button><div class="host"><claude-share></claude-share><claude-comment></claude-comment></div>`;
  },
  p_away() { return `<div class="party">${icon('temple')}<p>You were away for <b>${fmtTime(Game.away.t)}</b>. The ticket booths kept working at a much slower pace.</p></div><p class="left">${cashHtml('ac', '+' + fmt(Game.away.coins))}</p><button class="buy" data-do="close"><span>Back to ${CITY.name}</span></button>`; },
  away() { this.show('away'); },

  /* ---- five times a second ---- */
  refresh() {
    const s = Game.s, set = (id, v) => { const e = document.getElementById(id); if (e && e.textContent !== v) e.textContent = v; }, dis = (id, d) => { const e = document.getElementById(id); if (e && e.disabled !== d) e.disabled = d; };
    set('cash', fmt(s.coins)); set('rate', fmt(Game.perSec()) + '/s'); set('gems', fmt(s.gems));
    const hr = Game.hour(), dark = hr < 6 || hr >= 19.5; set('clockT', `${Math.floor(hr)}:${Math.floor(hr % 1 * 6)}0`); if (this.dark !== dark) { this.dark = dark; $('#clockI').innerHTML = icon(dark ? 'moon' : 'sun', 1); }
    $('#festaLeft').hidden = !(s.festa > 0); set('festaT', '2x ' + fmtTime(s.festa)); $('#vip').hidden = !view.people.vip.p || view.people.vip.p.state === 'gone';
    const badge = (m, n) => { const e = $(`#d-${m} em`); e.hidden = !n; if (n) e.textContent = n; };
    badge('goals', Game.openQuests().filter((q) => q.done).length); badge('world', CITIES.filter((c) => !Game.w.cities[c.id] && Game.stars() >= c.stars).length); badge('projects', PROJECTS.filter((p) => !s.projects[p.id] && s.coins >= p.cost).length); badge('list', LANDMARKS.filter((l) => !Game.lv(l.id) && s.coins >= l.unlock).length);
    for (const l of LANDMARKS) { const t = this.tags[l.id], lv = Game.lv(l.id), h = view.people.places[l.id], st = view.stage(l.id); t.el.classList.toggle('locked', !lv); t.el.classList.toggle('closed', !Game.isOpenAt(l)); t.el.classList.toggle('can', lv ? s.coins >= Game.cost(l) : s.coins >= l.unlock); if (lv) t.n.textContent = `${h.inside.length}/${GROUP[st]}`; else t.price.textContent = fmt(l.unlock); t.el.classList.toggle('hint', !!this.hint && l === LANDMARKS[0]); }
    if (!this.mode) return;
    const narrow = view.size()[0] < 900; if (narrow) { /* centre the attraction in the strip left above the panel */
      const H = view.size()[1], top = 80, mid = (top + $('#sheet').offsetTop) / 2; view.cam.tLift = Math.max(0, (H / 2 - mid) / H * 2 * Math.tan(view.camera.fov * Math.PI / 360) / Math.sin(view.cam.el));
    } else view.cam.tLift = 0; view.cam.tSide = narrow ? 0 : 212;
    const l = this.land; if (this.keyOf() !== this.key) this.render();
    if (this.mode === 'land') {
      const lv = Game.lv(l.id); if (!lv) { dis('unlock', s.coins < l.unlock); return; }
      const nx = nextStageLevel(lv), prev = [...STAGE_LEVELS].reverse().find((v) => v <= lv), base = lv >= 100 ? Math.floor(lv / LATE_STEP) * LATE_STEP : prev, st = Game.stage(l.id), n = Game.amount(l, this.buy), c = Game.cost(l, n);
      set('lv', `Level ${lv}`); set('ln', lv >= 100 ? `x2 income at ${nx}` : `${STAGE_NAMES[st]} at ${nx}, income x${STAGE_MULT[st]}`); $('#lb').style.width = (lv - base) / (nx - base) * 100 + '%';
      set('pt', fmt(Game.payout(l))); set('tt', Game.tourTime(l) + 's'); set('ps', fmt(Game.rate(l)));
      const on = Game.isOpenAt(l), oh = document.getElementById('ohI'); set('oh', !l.hours ? 'Open day and night' : on ? `Open until ${clockText(l.hours[1])}` : `Closed, opens at ${clockText(l.hours[0])}`); if (oh.dataset.on !== String(on)) { oh.dataset.on = on; oh.innerHTML = icon(on ? 'sun' : 'moon', 1); }
      set('bn', `Upgrade +${n}`); set('bg', `+${fmt((Game.payout(l, lv + n) - Game.payout(l)) / Game.tourTime(l))} per second`); set('bc', fmt(c)); dis('buy', s.coins < c); dis('hire', s.coins < l.guide);
      document.querySelectorAll('#sheet .seg button').forEach((b) => b.classList.toggle('on', b.dataset.v === String(this.buy)));
    }
    if (this.mode === 'list') for (const a of LANDMARKS) { const lv = Game.lv(a.id); set('ll-' + a.id, lv ? `Level ${lv}, ${!a.hours ? 'always open' : Game.isOpenAt(a) ? 'open until ' + clockText(a.hours[1]) : 'opens at ' + clockText(a.hours[0])}` : 'Not open yet'); if (lv) set('lr-' + a.id, fmt(Game.rate(a))); }
    if (this.mode === 'projects') document.querySelectorAll('#sheet [data-cost]').forEach((b) => { b.disabled = s.coins < +b.dataset.cost; });
    if (this.mode === 'projects' && this.tab === 'services') { const j = view.services.now.job, e = $('#call'), v = j && SERVICES.find((q) => q.id === j.id); e.hidden = !j; if (j) { if (e.dataset.id !== j.id) { e.dataset.id = j.id; $('i', e).innerHTML = icon(j.id); } set('callN', v.event); set('callT', j.post.state === 'work' ? v.busy : v.going); } }
    if (this.mode === 'festa') { set('fl', s.festa > 0 ? `Party on for ${fmtTime(s.festa)}` : 'No party right now'); dis('fb', s.gems < FESTA.gems || s.festa + FESTA.seconds > FESTA.max + 1); }
    if (this.mode === 'goals') for (const o of Game.openQuests()) { const b = document.getElementById('qb-' + o.i); if (b) b.style.width = o.have / o.want * 100 + '%'; set('qt-' + o.i, `${o.have} of ${o.want}`); dis('qc-' + o.i, !o.done); }
  },

  /* ---- every frame ---- */
  frame(t, dt) {
    const put = (e, p, s) => { e.style.transform = `translate(${p.x.toFixed(1)}px,${p.y.toFixed(1)}px)${s ? ` scale(${s})` : ''}`; };
    for (const id in this.tags) {
      const g = this.tags[id], l = BY_ID[id], v = view.sites[id], p = view.project(l.x, v.out.h + 0.6, l.z), b = view.project(l.x, 1, l.z), ok = p.ok || (b.ok && b.y > 140); g.el.hidden = !ok; g.at = null; if (!ok) continue;
      if (b.y > 140) p.y = Math.max(p.y, 108); /* the label of a tall tower stays on screen */ put(g.el, p, view.cam.dist > 125 && 0.82); g.at = p; if (Game.lv(id)) g.pie.style.setProperty('--p', (Game.tours[id] || 0) * 100 + '%');
    }
    for (const f of this.floats) { if (f.t > 1.3) { if (!f.e.hidden) f.e.hidden = true; continue; } f.t += dt; const p = view.project(f.x, f.y + f.t * 2.2, f.z); f.e.hidden = !p.ok; put(f.e, p); f.e.style.opacity = f.t > 0.9 ? (1.3 - f.t) / 0.4 : 1; }
    /* Speech bubbles: a few a minute, and only where nothing else is written. Two that drift together: the older one goes. */
    const near = (s, o, w, h) => o && Math.abs(s.x - o.x) < w && Math.abs(s.y - o.y) < h, spot = (q) => view.project(q.x, q.y + 1.75 * q.size, q.z), [b0, b1] = this.bubbles; if (b0.p && b1.p && near(spot(b0.p), spot(b1.p), 210, 70)) (b0.next < b1.next ? b0 : b1).next = 0;
    for (const b of this.bubbles) {
      b.next -= dt;
      if (b.p && (b.next <= 0 || b.p.state === 'gone')) { b.p = null; b.e.hidden = true; b.next = 14 + Math.random() * 14; }
      if (!b.p && b.next <= 0) { b.next = 1; if (view.cam.dist > 95) continue; const [W, H] = view.size(), c = view.people.list.filter((q) => { if (q.kind === 'vip' || !['look', 'queue', 'guide'].includes(q.state)) return false; const s = spot(q); return s.x > W * 0.15 && s.x < W * 0.8 && s.y > H * 0.2 && s.y < H * 0.7 && !this.bubbles.some((o) => o.p && near(s, spot(o.p), 240, 90)) && !Object.values(this.tags).some((g) => near(s, g.at, 190, 64)); }), q = c[Math.floor(Math.random() * c.length)]; if (!q) continue; const L = q.kind === 'guide' ? CITY.guideLines : q.state === 'queue' ? QUEUE_LINES : CITY.touristLines; b.p = q; b.next = 3.2; b.e.textContent = L[Math.floor(Math.random() * L.length)]; b.e.hidden = false; }
      if (b.p) put(b.e, spot(b.p));
    }
    { const j = view.services.now.job, a = $('#alert'), p = j && view.project(j.q.x, j.q.house ? j.q.h + 2.6 : 2.5, j.q.z); a.hidden = !p || !p.ok; if (!a.hidden) { if (a.dataset.id !== j.id) { a.dataset.id = j.id; a.innerHTML = icon(j.id); a.setAttribute('aria-label', SERVICES.find((q) => q.id === j.id).event); } a.classList.toggle('busy', j.post.state === 'work'); put(a, p); } }
    const vp = view.people.vip.p; const ve = $('#vipTag'); ve.hidden = !vp || vp.state === 'gone'; if (vp) { const p = view.project(vp.x, 2.5, vp.z); ve.hidden = ve.hidden || !p.ok; put(ve, p); }
    this.frameThumbs();
  },
  frameThumbs() { this.n = (this.n || 0) + 1; if (this.thumbQ.length && this.n % 4 === 0) this.makeThumb(...this.thumbQ.shift()); },

  float(p, text, cls, ic = 'cash') { const f = this.floats.reduce((a, b) => b.t > a.t ? b : a); Object.assign(f, { x: p.x, y: p.y || 2, z: p.z, t: 0 }); f.e.className = 'float ' + (cls || ''); f.e.innerHTML = icon(ic, 1) + `<b>${text}</b>`; },
  toast(text) { const e = document.createElement('div'); e.textContent = text; $('#toasts').replaceChildren(e); clearTimeout(this.tt); this.tt = setTimeout(() => e.remove(), 3600); },
  sign(top, name, text) { const b = $('#banner'); b.innerHTML = `<small>${top}</small><b>${name}</b><span>${text}</span>`; b.hidden = false; b.classList.remove('in'); void b.offsetWidth; b.classList.add('in'); clearTimeout(this.bt); this.bt = setTimeout(() => { b.hidden = true; }, 2900); },

  /* ---- little portraits of every stage, rendered once ---- */
  wantThumb(l, s) { if (!this.thumbs[l.id + s] && !this.thumbQ.some((q) => q[0] === l && q[1] === s)) this.thumbQ.push([l, s]); },
  makeThumb(l, s) {
    if (!this.tr) {
      const r = new THREE.WebGLRenderer({ antialias: true, alpha: true, preserveDrawingBuffer: true }); r.setSize(200, 160, false); const sc = new THREE.Scene(); sc.add(new THREE.HemisphereLight('#dff1ff', '#f2b98a', 1.75)); const d = new THREE.DirectionalLight('#fff0d2', 2.15); d.position.set(-0.46, 1, 0.62); sc.add(d); this.tr = { r, sc, cam: new THREE.PerspectiveCamera(24, 1.25, 1, 300) };
    }
    const { r, sc, cam } = this.tr, k = new Kit(100 + s), out = { jets: [], flames: [] }; l.build(k, s, out); const g = k.geometry(), m = new THREE.Mesh(g, MAT), n = [fxUniforms.uNight.value, fxUniforms.uWin.value]; fxUniforms.uNight.value = fxUniforms.uWin.value = 0; m.rotation.y = l.id === 'circus' ? 0 : 0.35; sc.add(m);
    const D = Math.max(l.w, l.d, out.h * 1.25) * 2.5, tall = out.h > Math.max(l.w, l.d); cam.position.set(D * 0.62, D * (tall ? 0.45 : 0.6), D * 0.62); cam.lookAt(0, out.h * (tall ? 0.44 : 0.3), 0); if (l.mount) { cam.position.set(66, 100, 124); cam.lookAt(-2, 14, -30); if (s < 3) { cam.position.set(30, 32, 52); cam.lookAt(1, 3.5, -3); } /* no runs yet: the valley station fills the picture */ } if (l.shot) { cam.position.set(...l.shot[0].map((v, i) => l.shot[1][i] + (v - l.shot[1][i]) * 0.8)); cam.lookAt(...l.shot[1]); } r.render(sc, cam); [fxUniforms.uNight.value, fxUniforms.uWin.value] = n; const url = r.domElement.toDataURL('image/png'); sc.remove(m); g.dispose(); this.thumbs[l.id + s] = url;
    document.querySelectorAll(`[data-thumb="${l.id}${s}"]`).forEach((e) => { e.src = url; });
  }
};
