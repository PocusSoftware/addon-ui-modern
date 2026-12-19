import { mount } from "svelte";
import App from "./App.svelte";
import "./style.css";

export const { receive } = mount(App, { target: document.body });
