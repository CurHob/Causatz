# Causatz v1.1



Disclaimer: Causatz was not designed to outperform caustic lighting solvers, like LuxCore and YafaRay engine, or Caustics Baking extension, all of which are far more integrated into the rendering workflow. It was designed as an experiment, merely to outperform the pure path-tracer approach of the Cycles engine, which is built into Blender. And this program is written in slow, Godot-language code, which is similar to Python (interpreted language), proving just how unsuited Cycles' approach is to caustics rendering. The workflow is awkward and manually intensive, because the calculations happen separately from the values of one image, which will need to be rendered from the perspective of looking down from a light source (which will henceforth be known as the "Light POV"), imposing among others the following limitations:



\###Only one "light source" can be used
###Objects must be purely Gloss. or purely Refraction. They cannot have tint variation that affects the caustic lighting, because the color data in the Light POV determines where each photon is on the ground
###The ground UVs visible in the Light POV cannot overlap



I want to make clear that the intention in publishing this source code is to make this experiment freely available to mess with. So if that is explicitly your idea of fun, have at it by all means. However, if your goal is to render caustics, other engines (including free ones like Luxcore) are much easier to use, AND enable you to animate caustics.



If you want to render a still image of a glass or other refractive (or glossy) object (diamond, water, metal etc.), or an animation where neither the light or the object moves, this program is designed to take an image rendered from a light source, and transform it into an image of caustics mapped to the ground surface. If done correctly (as covered below), this will result in WAY clearer and more accurate-looking caustics than any path tracer can ever dream of, which when imported back into place in Blender, will match the original object if done correctly.



#### WORKFLOW:



Before you get into the 3D side of things, I recommend first getting the Causatz project up and running, as you can then navigate to that location to save the Light POV directly there. Here is how to do that:



Download this project and save/decompress to whatever location you want. Download Godot 4.7 or later and open that as well. In Godot, navigate to the project from the list window (the one that Godot opens first) and select "Edit". The project contains by default one EXR image rendered using the above steps. If you were to press Play now, it will run this image through and create a caustic map, but it will look like it's throwing white dots everywhere because, for the sake of optimizing your download, and... like, actually being able to publish this (default Git doesn't allow files over 100MB), the example image contains way less photons than what I was testing with. This illustrates why you want to render a higher resolution image - more pixels in the light POV means more photons to draw, thus resulting in clearer caustics.



Once you've done that first, and you then render the Light POV as below, you can save it directly into your 



* Step 1. Select the glass object and the surface you want to have caustics. Copy these objects (ctrl + C). In the top right, create a new Scene ("Caustics"), and paste these objects into it. This setup will make it easier to experiment and then revert back to your original setup if needed.



* Step 2. Snap Camera to the Light - Start with your Blender scene (or whatever 3D suite you use, but the workflow won't be the same) where you want to have caustics. Add a new camera. Set it as Active, select both the camera THEN the light, and press Shift + S. Click on "Selection to Active" to snap to the last object selected.



* Step 3. Point the camera to the Glass and zoom in. To do that, select the camera, and rotate on Global Z and Local X (press R and then X twice. Switch to the Camera tab in the Properties 	panel and change the Field of View to zoom in, as well as the Render Dimensions under the Output tab to fit the image dimensions to the glass. You want it to take close to as much screen space as possible in the render.



\*\* Speaking of Resolution, you want to set that very high (at least 4K, depending on your aspect ratio from earlier), since each pixel on this image will contribute a Photon to the final result. Also disable Denoising. (NOTE: Do not use an image larger than 16384px in either dimension, as Godot will not import it. Regardless as well, trying to render an image too large may crash Blender. \*\*



* Step 4. Give the Glass a new Material ("Refraction"). Change Surface to Refraction BSDF (this is pure refraction, whereas the Glass shader has reflections as well (meaning the caustics would appear as morphed somewhere in between reflective and refractive). If you want to cast REFLECTIVE caustics instead (as if the object is Metal), use the "Glossy BSDF" shader. To help minimize artifacts later, giving the Refraction BSDF shader a subtle amount of Roughness (e.g. 0.05) is recommended.



Optional: If you want to have a texture cast shadows in your caustics (like there's residue on the glass or something), you can mix the White color with pure Yellow using a mix color node, and drive the Factor socket on that node using your texture. Causatz will not render a photon if one of the source pixels has a blue value of 0, as it uses the Blue channel to tell which pixels on the Light POV are within the glass area. But otherwise, it uses the Blue value as the intensity for that photon (0.5 means the photon contributes half of the light). The effect is clearest when you have a sharp mask texture (in the example light POV, I use a noise texture that has been contrasted, to the point of almost being clipped.



* Step 5. Select the Ground (whatever the glass sits on), and make sure the UV coordinates of the object are not overlapping and are within the UV canvas (the square in the middle of the UV area showing either an Image or a Checkerboard). If you need the original UV map, add another one just for the Caustics.



* Step 6. Give the Ground a new Material ("Surface"). Go to the Shading tab to work with shader nodes. Add a Light Path node and a UV Map node. (If using a separate UV map to bake Caustics, select that one in the Material.) Multiply the UV map with the "Is Transmission Ray" from the Light Path (when light goes through glass). (If using shiny and refractive objects in the same shot, add the "Is Glossy Ray" and use that instead.) Also multiply it with Blue, and add that to the UV from before.



* Step 7. Go to your Render tab and set the sampling amount to 1. Any higher is unnecessary, as sampling each pixel 2 times would average their values, not increase the amount of *pixels in the Light POV* ("Photons"). Render the image. You should have what looks something like a normal map. Now save the image (Image -> Save) into the Causatz project folder as an EXR. EXR images store high dynamic range values for each pixel, so Blender actually doesn't do any color management when saving them. Theoretically the "Float (Full)" setting shouldn't be needed for 0-1 image coordinates, but the format is designed to store HDR data outside that range, so perhaps this is why in my experience, "Float (Half)", which is 16-bit, made a noticeable difference to the where photons are drawn. So I'd keep it at Full, especially to use De-Artifacting.



That's it! You now have the Light POV, and are ready to import it into Godot.



#### USING CAUSATZ:



Open the project Scene (Causatz\_Base/Sprite2D.tscn). Select the "DestImage" node to see settings for configuring Causatz in the Inspector. To see this working, drag the image you just rendered into the "Source Image" script variable, which appears at the top of the Inspector. Press "Play" on the top right section of Godot. This will start the program, and at first the image should look black, but then the program will run through a few rows of your source image at a time, depending on how long each row takes to draw. You should gradually start to see the caustics forming. Once the process completes, you should see a message in the Output window in Godot, telling you it's done drawing. As that message also says, if you change any of the settings under the "Colors" subgroup, you will then have to press the Right arrow to update them (although running the project again also works).



#### IMPORT BACK TO BLENDER:

Pressing ENTER (with the project running) will then save that image into your Project folder under the name specified in your "imageName" string variable in the Inspector. If you try to re-save under the same name then it may not work; in that case just change the Image Name variable to something else.

Once you have this image, right-click on it in the project (FileSystem tab), and select "Show in Explorer". In Blender, go back to your original Scene and select the ground. In the material (assuming you are using Principled BSDF setup), plug the image into the Emission socket (color). Now, because of the way this program works, how bright these should be is anyone's guess. So if it looks incorrect (as if it doesn't match the light), or you want artistic license, change the Emission Strength to suit.



NOTE: If there is enough contrast or dark area in the Diffuse Color (in my example, I used the Checker Texture), the caustics may look pasted over. This is because when light goes through glass and hits things, dark areas still absorb light. So to make them look integrated, add a Mix node and drop it in between the image and the Emission color. Set this to Multiply, and plug the diffuse color into the "B" input (second color). You can now adjust the Factor value if you want this to be less intense (which may not look accurate, but can be good if you want caustics more visible just for show).





#### 

#### VARIABLES



* Source Image: Light POV that will be used to draw caustics.
* Target Size: The size of image that will be created as a target to draw the caustics to it.



* Caustics Color: Allows you to tint caustics (e.g. setting this to Red will turn caustics Red, as if the glass is Red). If your object is tinted, you can select its color in your 3D software, copy the Hex Code, and paste it into Godot.
* Caustics Exposure: Multiplies the brightness of each pixel. (The actual target image is 16-bit, so the value of a photon is 1 / 65536, which gets scaled and converted to sRGB in order to display the result, accounting for source and target resolutions.)
* Enable Clipping: Clips out low-light areas, where there are more stray photons.
* Clip Min: Smallest brightness drawn to final image from the target.
* Clip Fade: Softens clipping effect. Clip fade of 1 extends all the way to black. Example: If Clip min is 0.5, and Clip Fade is 0.25, a value of 0.25 will be fully clipped, and a value of 0.375 will be darkened by half.



Note on DE-ARTIFACTING - Deartifacting uses coordinate differentials between each photon (horizontal and vertical), to basically blur each photon's contribution based on how sparse the photons are, by drawing in a grid of different positions, which is shaped like some variant of a parallelogram.



Basically, it can help with the swirly line artifacts you might see from the trajectory of the source rows/columns, at least in some areas. However, it can also create glowy-looking results, and isn't guaranteed to resolve artifacts in every area. The best use of this is if your glass object has a small amount of roughness, like 0.05. This won't diffuse the photons enough to cause that much blur on its own, but it will produce just enough variation in the differentials that when you increase the Blur Mult, that will scale them up, which will blur out those stubborn areas without making everything else way too blurry. You can experiment with the roughness if you find yourself needing to increase the Blur Mult too much.



* Quality: Number of samples drawn to target for each photon = x \* y. Example: If X = 3 and Y = 5, 15 photons will be drawn. If quality is set to (1, 5), the blur will go along the same direction the row is traveling. Whereas with (5, 1), it will be perpendicular. (5, 5) is simply a rotated box blurring effect whose size is dependent on the row travel for each photon.



* Adaptive: This enables a feature that will repeatedly halve the grid dimensions until it more closely matches the differential length, and compensate by contributing higher values at a time, optimizing small differentials (e.g most pixels). NOTE: If this is enabled, it is recommended to set quality values to power of 2 numbers (e.g 32 \* 32). PO2 numbers will evenly divide, preserving accuracy in sampling contribution.



* Blur Mult: Scales the differential, resulting in more blur. If Quality is high, this can slow down the program drastically if Adaptive quality is used. More blur requires higher quality to suit.



* Quality Scale: Controls how small the differential has to be for Causatz to save time, as discussed above. Higher values mean that more individual contributions will be made to the same pixel, giving you a better result on the sub-pixel level, like a sort of anti-aliasing.
* Min. Quality: Minimum amount of pixels that need to be drawn.



Basically, De-artifacting can help with these line shapes to some extent. But it will always produce blur. If the size of your light source is not that big, the resulting image may be usable. But the best way to reduce artifacting by far is to use Passes.



PASSES - Having a high-resolution photon coordinate map can only go so far, as higher resolution images can crash whilst rendering. Plus, there's no randomization within each pixel as to where on the glass the photons will hit. A "pass" is basically an image, out of several, all of which have the glass in a slightly different position, giving you different pixels, and contribute to the resulting caustics map. The program will run through all the passes, and contribute each as photons to the target image.



In Blender, set the name of the output frames to "Pass", and change the output folder to the "Passes" folder in Causatz. That way your animation frames will output as "Pass0000", then "Pass0001", "Pass0002", and so on. You also now don't need to render high-res images, because you can render an animation as long as you want to get hundreds of passes. This will also help you to get more randomization of sampled positions on the sub-pixel level.

Speaking of which, the camera needs to face in a slightly different direction every frame, as each pixel in the image has to be in a different position on the glass. To do this, go to the Animation Tab, then change the animation view (where it says "Dope Sheet") to be the Graph Editor. Select the camera and add a key frame under "Delta Rotation" in the Object panel. Now in the Graph editor, select the "Modifiers" Tab on the right side. Add a Noise modifier to both the X and Y component of the delta rotation, and change the Phase value on one of them. The rotation should not be in sync on both axes. Set the Strength to something low enough that the camera is jittering around slightly, but the glass is not going out of frame. Render an animation, and you get variations with slightly different pixel positions on screen.

In Godot, select the DestImage node and go to the "Multipass" section of the script variables. Set "Passes" to the number of passes you rendered in your animation.



* Passes Folder name: The name of the folder which Causatz will load passes from.
* Passes: The number of passes in this folder.
* Pass 1 Number: The numbering for the first pass (the first frame of your animation). Example: If start of Blender frame range is set to 256, set this to 256. It will automatically load the file named "Pass0256" based on Blender's name conventions for output frames.



#### LIMITATIONS:



If the glass moves, the caustics no longer match the objects and will therefore have to be redone. Since this workflow is entirely manual, trying to use it every frame in an animation would defeat its purpose. Beyond that, you cannot tint individual objects or have an object's detail casting shadows in the caustics, and since this program uses a zoomed-in frame of whatever size the object is to make use of image space, it's anyone's guess as to how bright the caustics should be. In cases where you need animations of the light or glass moving, or you want accurate lighting, use a rendering engine which has a photon mapper or caustics solver, like Appleseed or Corona.



Anyway, this was really just an experiment if nothing else. I hope someone finds it interesting or useful for something though.







PLANNED FEATURES:



Per-pass Hue (dispersion)

Adaptive De-artifact quality (based on estimated sparseness)

Textured caustics (based on B channel)

